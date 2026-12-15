import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend/repository_providers.dart';
import '../../core/session/session_controller.dart';
import '../chat/attachments/attachment_store.dart';
import '../chat/attachments/attachment_tray.dart';
import '../chat/attachments/attachment_widgets.dart';
import 'share_source.dart';

/// Isi Bagikan yang sudah lolos pemeriksaan sesi dan kemampuan server, dan
/// menunggu Chat menyiapkannya di kotak tulis/baki (D10). Berkasnya masih
/// mentah: jenis dan ukuran diperiksa saat masuk baki seperti pilihan biasa.
class PendingShare {
  const PendingShare({
    this.text,
    this.files = const [],
    this.messages = const [],
  });

  final String? text;
  final List<RawPick> files;

  /// Penjelasan jujur untuk owner (terlalu besar, server belum menerima).
  final List<String> messages;

  PendingShare merge(PendingShare other) => PendingShare(
    text: [text, other.text].whereType<String>().join('\n\n').nullIfEmpty,
    files: [...files, ...other.files],
    messages: [...messages, ...other.messages],
  );
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}

/// Menerima isi Bagikan dari Android dan menolak yang tidak boleh masuk:
/// - belum pairing / sesi habis: ditolak, **tidak disimpan** (berkasnya
///   dibuang), layar Pairing menjelaskan;
/// - server belum menerima berkas: berkas dibuang, teks/tautan tetap;
/// - tidak pernah mengirim otomatis.
class ShareIntake extends Notifier<PendingShare?> {
  @override
  PendingShare? build() {
    final source = ref.read(shareSourceProvider);
    source.listen((p) => unawaited(_onPayload(p)));
    unawaited(() async {
      for (final p in await source.takePending()) {
        await _onPayload(p);
      }
    }());
    return null;
  }

  /// Chat mengambil isinya (sekali).
  PendingShare? take() {
    final s = state;
    state = null;
    return s;
  }

  Future<void> _onPayload(SharePayload payload) async {
    if (payload.isEmpty) return;
    final status = await _settled();
    if (!ref.mounted) {
      await _discard(payload.files);
      return;
    }
    if (status != SessionStatus.signedIn) {
      await _discard(payload.files);
      ref.read(sessionProvider.notifier).showNotice(AttachCopy.sharePairFirst);
      return;
    }
    var files = payload.files;
    final messages = <String>[];
    for (final name in payload.tooLarge) {
      messages.add(
        rejectionMessage(
          RejectedPick(name, RejectReason.tooLarge),
          ref.read(uploadLimitsProvider),
        ),
      );
    }
    if (payload.skipped > 0) {
      messages.add('Beberapa berkas tidak bisa dibaca atau terlalu banyak.');
    }
    final hasFiles = files.isNotEmpty || payload.tooLarge.isNotEmpty;
    if (hasFiles && !await _serverAcceptsFiles()) {
      await _discard(files);
      files = const [];
      messages
        ..clear()
        ..add(AttachCopy.shareNoFiles);
    }
    if (!ref.mounted) {
      await _discard(files);
      return;
    }
    final next = PendingShare(
      text: payload.text,
      files: files,
      messages: messages,
    );
    state = state == null ? next : state!.merge(next);
  }

  /// Menunggu status sesi selesai dimuat (peluncuran dingin).
  Future<SessionStatus> _settled() async {
    final now = ref.read(sessionProvider).status;
    if (now != SessionStatus.loading) return now;
    final done = Completer<SessionStatus>();
    final sub = ref.listen(sessionProvider.select((s) => s.status), (_, next) {
      if (next != SessionStatus.loading && !done.isCompleted) {
        done.complete(next);
      }
    });
    try {
      return await done.future.timeout(
        const Duration(seconds: 10),
        onTimeout: () => SessionStatus.signedOut,
      );
    } finally {
      sub.close();
    }
  }

  /// `me` yang gagal (offline) tidak menghalangi: D10 "Offline tetap
  /// disiapkan"; server yang menolak saat Kirim ditangani seperti biasa.
  Future<bool> _serverAcceptsFiles() async {
    try {
      final me = await ref.read(meProvider.future);
      return me.capabilities.attachments;
    } on Object {
      return true;
    }
  }

  /// Membuang salinan Bagikan (file + foldernya di `hyera_share`).
  Future<void> _discard(Iterable<RawPick> files) async {
    for (final f in files) {
      try {
        final file = File(f.path);
        if (file.existsSync()) await file.delete();
        final dir = file.parent;
        if (dir.parent.path.endsWith('hyera_share') && dir.existsSync()) {
          await dir.delete(recursive: true);
        }
      } on FileSystemException {
        // Kotlin menyapu sisa saat peluncuran biasa berikutnya.
      }
    }
  }
}

final shareIntakeProvider = NotifierProvider<ShareIntake, PendingShare?>(
  ShareIntake.new,
);
