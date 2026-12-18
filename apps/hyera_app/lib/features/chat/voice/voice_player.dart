import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

/// Pemutar untuk **berkas lokal saja** (Dengar ulang dan bubble selama
/// salinan ada). Antarmuka tipis agar widget diuji dengan pemutar tiruan.
abstract interface class VoicePlayer {
  /// Memuat berkas; mengembalikan durasi bila diketahui. Melempar bila
  /// berkas tidak bisa diputar.
  Future<Duration?> load(String path);

  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);

  Stream<Duration> get position;
  Stream<bool> get playing;

  /// Terbit `true` saat sampai di akhir.
  Stream<bool> get completed;

  Future<void> dispose();
}

class JustAudioVoicePlayer implements VoicePlayer {
  JustAudioVoicePlayer([AudioPlayer? player])
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<Duration?> load(String path) => _player.setFilePath(path);

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Stream<Duration> get position => _player.positionStream;

  @override
  Stream<bool> get playing => _player.playingStream;

  @override
  Stream<bool> get completed =>
      _player.processingStateStream.map((s) => s == ProcessingState.completed);

  @override
  Future<void> dispose() => _player.dispose();
}

/// Pabrik pemutar; satu pemutar per widget, dibuang bersama widget.
final voicePlayerFactoryProvider = Provider<VoicePlayer Function()>(
  (ref) => JustAudioVoicePlayer.new,
);
