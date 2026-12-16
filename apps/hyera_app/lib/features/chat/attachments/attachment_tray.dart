import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/models.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/session/session_controller.dart';
import 'attachment_models.dart';
import 'attachment_picker.dart';
import 'attachment_rules.dart';
import 'attachment_store.dart';

final attachmentStoreProvider = Provider<AttachmentStore>(
  (ref) => AttachmentStore(),
);

/// Batas unggah dari `me.limits` (cadangan bila `me` belum dimuat).
final uploadLimitsProvider = Provider<UploadLimits>(
  (ref) => ref.watch(meProvider).value?.limits ?? UploadLimits.fallback,
);

/// Pilihan yang menunggu keputusan owner (sheet D8).
class PendingAdd {
  const PendingAdd(this.plan);

  final AddPlan plan;
}

/// Hasil satu kali memilih/menerima berkas, untuk UI.
class AddResult {
  const AddResult({
    this.messages = const [],
    this.pending,
    this.full = false,
    this.permissionDenied = false,
    this.added = 0,
  });

  /// Penolakan per berkas (terlalu besar, jenis tak didukung).
  final List<String> messages;

  /// Perlu sheet: terlalu banyak foto atau campuran jenis.
  final PendingAdd? pending;

  /// Baki sudah penuh untuk jenis ini.
  final bool full;
  final bool permissionDenied;
  final int added;
}

/// Baki lampiran di atas kotak tulis. Hanya di memori dan cache lokal; tidak
/// ada byte yang dikirim sebelum Kirim. Dikosongkan (dengan menghapus salinan)
/// saat sesi berakhir.
class AttachmentTrayController extends Notifier<List<PickedAttachment>> {
  @override
  List<PickedAttachment> build() {
    ref.listen(sessionProvider.select((s) => s.status), (_, next) {
      if (next == SessionStatus.signedOut) unawaited(clear());
    });
    return const [];
  }

  AttachmentStore get _store => ref.read(attachmentStoreProvider);
  UploadLimits get _limits => ref.read(uploadLimitsProvider);
  AttachmentRules get _rules => AttachmentRules(_limits);

  bool get isFull => _rules.isFull(state);

  // ---- Memilih ----

  Future<AddResult> takePhoto() => _guard(() async {
    final pick = await ref.read(attachmentPickerProvider).takePhoto();
    return addRaw([?pick]);
  });

  Future<AddResult> pickPhotos() => _guard(() async {
    final room = state.isEmpty || state.first.group != AttachmentGroup.images
        ? _limits.maxImagesPerMessage
        : _limits.maxImagesPerMessage - state.length;
    final picks = await ref
        .read(attachmentPickerProvider)
        .pickPhotos(limit: room < 1 ? 1 : room + 1);
    return addRaw(picks);
  });

  Future<AddResult> pickFile() => _guard(() async {
    final pick = await ref.read(attachmentPickerProvider).pickFile();
    return addRaw([?pick]);
  });

  Future<AddResult> _guard(Future<AddResult> Function() body) async {
    try {
      return await body();
    } on PickerPermissionDenied {
      return const AddResult(permissionDenied: true);
    }
  }

  /// Memeriksa [picks] (ukuran dulu, lalu jenis dari isi), lalu menimbang
  /// terhadap isi baki. Pilihan yang butuh keputusan dikembalikan sebagai
  /// [AddResult.pending]; selama itu berkasnya belum masuk baki.
  Future<AddResult> addRaw(List<RawPick> picks) async {
    if (picks.isEmpty) return const AddResult();
    final vetted = await _store.vet(picks, _limits);
    final messages = [
      for (final r in vetted.rejected) rejectionMessage(r, _limits),
    ];
    if (vetted.accepted.isEmpty) return AddResult(messages: messages);
    final plan = _rules.plan(state, vetted.accepted);
    switch (plan) {
      case AddAll(:final items):
        state = [...state, ...items];
        return AddResult(messages: messages, added: items.length);
      case AddFull():
        await _store.deleteAll(vetted.accepted);
        return AddResult(messages: messages, full: true);
      case AddTooManyImages() || AddMixed():
        return AddResult(messages: messages, pending: PendingAdd(plan));
    }
  }

  // ---- Keputusan owner ----

  /// "Ambil N pertama": sisanya dibuang dari cache.
  Future<void> takeFirst(PendingAdd pending) async {
    final plan = pending.plan;
    if (plan is! AddTooManyImages) return;
    final keep = plan.items.take(plan.take).toList();
    await _store.deleteAll(plan.items.skip(plan.take));
    state = [...state, ...keep];
  }

  /// "Ganti lampiran": isi lama dibuang, pilihan baru masuk (dipangkas bila
  /// lebih dari batas foto).
  Future<void> replaceWith(PendingAdd pending) async {
    final plan = pending.plan;
    final incoming = switch (plan) {
      AddMixed(:final items) => items,
      AddTooManyImages(:final items) => items,
      _ => const <PickedAttachment>[],
    };
    final next = _fitReplacement(incoming);
    await _store.deleteAll(incoming.where((i) => !next.contains(i)));
    await _store.deleteAll(state);
    state = next;
  }

  List<PickedAttachment> _fitReplacement(List<PickedAttachment> incoming) {
    if (incoming.isEmpty) return const [];
    final group = incoming.first.group;
    final sameGroup = incoming.where((i) => i.group == group).toList();
    final max = group == AttachmentGroup.images
        ? _limits.maxImagesPerMessage
        : 1;
    return sameGroup.take(max).toList();
  }

  /// "Pertahankan" / Batal: pilihan baru dibuang, baki tidak berubah.
  Future<void> discard(PendingAdd pending) async {
    final plan = pending.plan;
    final items = switch (plan) {
      AddMixed(:final items) => items,
      AddTooManyImages(:final items) => items,
      _ => const <PickedAttachment>[],
    };
    await _store.deleteAll(items);
  }

  // ---- Mengubah baki ----

  /// ✕ pada satu item: salinan lokalnya dihapus.
  Future<void> remove(String id) async {
    final gone = state.where((i) => i.id == id).toList();
    state = [
      for (final i in state)
        if (i.id != id) i,
    ];
    await _store.deleteAll(gone);
  }

  /// Mengosongkan baki dan menghapus semua salinan lokalnya.
  Future<void> clear() async {
    final gone = state;
    state = const [];
    await _store.deleteAll(gone);
  }

  /// Baki kosong **tanpa** menghapus berkas: kepemilikan pindah ke pesan yang
  /// dikirim (dihapus sesudah `202`, dibatalkan, atau dibuang).
  List<PickedAttachment> takeForSend() {
    final items = state;
    state = const [];
    return items;
  }

  /// Mengembalikan lampiran ke baki (Batal saat unggah, "Kembalikan ke kotak
  /// tulis"). Berkas lama di baki, bila ada, dibuang agar tidak bercampur.
  Future<void> restore(List<PickedAttachment> items) async {
    await _store.deleteAll(state);
    state = items;
  }
}

final attachmentTrayProvider =
    NotifierProvider<AttachmentTrayController, List<PickedAttachment>>(
      AttachmentTrayController.new,
    );
