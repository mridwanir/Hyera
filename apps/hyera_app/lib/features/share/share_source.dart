import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chat/attachments/attachment_store.dart';

/// Satu kali Bagikan dari aplikasi lain, apa adanya dari Android: teks/tautan
/// dan berkas yang SUDAH disalin Kotlin ke cache App (≤ 20 MB). Nama dan MIME
/// pengirim belum dipercaya; jenis diendus di Dart lewat [AttachmentStore].
class SharePayload {
  const SharePayload({
    this.text,
    this.files = const [],
    this.tooLarge = const [],
    this.skipped = 0,
  });

  /// Dari channel; bentuk tak dikenal diabaikan, bukan dipercaya.
  factory SharePayload.fromMap(Object? raw) {
    if (raw is! Map) return const SharePayload();
    final text = raw['text'];
    final files = <RawPick>[];
    final rawFiles = raw['files'];
    if (rawFiles is List) {
      for (final f in rawFiles) {
        if (f is! Map) continue;
        final path = f['path'];
        final name = f['name'];
        final size = f['size'];
        if (path is String && path.isNotEmpty) {
          files.add(
            RawPick(
              path: path,
              name: name is String ? name : 'berkas',
              size: size is int ? size : 0,
            ),
          );
        }
      }
    }
    final tooLarge = raw['tooLarge'];
    final skipped = raw['skipped'];
    return SharePayload(
      text: text is String && text.trim().isNotEmpty ? text : null,
      files: files,
      tooLarge: tooLarge is List ? tooLarge.whereType<String>().toList() : [],
      skipped: skipped is int ? skipped : 0,
    );
  }

  final String? text;
  final List<RawPick> files;

  /// Nama berkas yang dihentikan Kotlin karena lewat batas (sudah dibuang).
  final List<String> tooLarge;

  /// Berkas yang tak bisa dibaca atau melewati batas jumlah.
  final int skipped;

  bool get isEmpty =>
      text == null && files.isEmpty && tooLarge.isEmpty && skipped == 0;
}

/// Sumber isi Bagikan. Satu channel: `takePending` (Dart → Kotlin) untuk isi
/// yang tiba sebelum Dart siap, `shared` (Kotlin → Dart) untuk sesudahnya.
abstract class ShareSource {
  Future<List<SharePayload>> takePending();
  void listen(void Function(SharePayload payload) onShared);
}

class MethodChannelShareSource implements ShareSource {
  MethodChannelShareSource([MethodChannel? channel])
    : _channel = channel ?? const MethodChannel('id.my.hyera/share');

  final MethodChannel _channel;

  @override
  Future<List<SharePayload>> takePending() async {
    try {
      final raw = await _channel.invokeMethod<List<Object?>>('takePending');
      return [for (final r in raw ?? const []) SharePayload.fromMap(r)];
    } on MissingPluginException {
      return const []; // bukan Android, atau test tanpa channel
    } on PlatformException {
      return const [];
    }
  }

  @override
  void listen(void Function(SharePayload payload) onShared) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'shared') {
        onShared(SharePayload.fromMap(call.arguments));
      }
    });
  }
}

final shareSourceProvider = Provider<ShareSource>(
  (ref) => MethodChannelShareSource(),
);
