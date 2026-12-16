// ignore_for_file: close_sinks
import 'dart:async';
import 'dart:io';

import 'package:hyera_app/features/chat/voice/voice_player.dart';
import 'package:hyera_app/features/chat/voice/voice_recorder.dart';

/// Perekam tiruan: tidak menyentuh plugin mikrofon; menulis berkas kecil
/// sungguhan agar controller bisa membaca ukurannya.
class FakeVoiceRecorder implements VoiceRecorder {
  MicPermission request = MicPermission.granted;
  bool granted = true;
  bool startFails = false;
  final starts = <String>[];
  int cancels = 0;
  int stops = 0;
  String? _path;

  final _levels = StreamController<double>.broadcast();
  final _interrupts = StreamController<void>.broadcast();

  void level(double v) => _levels.add(v);
  void interrupt() => _interrupts.add(null);

  @override
  Future<bool> hasPermission() async => granted;

  @override
  Future<MicPermission> requestPermission() async {
    if (request == MicPermission.granted) granted = true;
    return request;
  }

  @override
  Future<void> start(String path) async {
    if (startFails) throw StateError('mikrofon direbut');
    starts.add(path);
    _path = path;
    File(path)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(List.filled(2048, 7));
  }

  @override
  Future<String?> stop() async {
    stops++;
    return _path;
  }

  @override
  Future<void> cancel() async {
    cancels++;
    final p = _path;
    if (p != null && File(p).existsSync()) File(p).deleteSync();
  }

  @override
  Stream<double> amplitude() => _levels.stream;

  @override
  Stream<void> interruptions() => _interrupts.stream;

  @override
  Future<void> dispose() async {}
}

/// Pemutar tiruan.
class FakeVoicePlayer implements VoicePlayer {
  FakeVoicePlayer({this.failLoad = false});

  final bool failLoad;
  bool isPlaying = false;
  String? loaded;
  final _pos = StreamController<Duration>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _done = StreamController<bool>.broadcast();

  @override
  Future<Duration?> load(String path) async {
    if (failLoad) throw StateError('tidak bisa diputar');
    loaded = path;
    return const Duration(seconds: 3);
  }

  @override
  Future<void> play() async {
    isPlaying = true;
    _playing.add(true);
  }

  @override
  Future<void> pause() async {
    isPlaying = false;
    _playing.add(false);
  }

  @override
  Future<void> seek(Duration position) async => _pos.add(position);

  @override
  Stream<Duration> get position => _pos.stream;

  @override
  Stream<bool> get playing => _playing.stream;

  @override
  Stream<bool> get completed => _done.stream;

  @override
  Future<void> dispose() async {}
}

class FakeSettingsOpener implements AppSettingsOpener {
  FakeSettingsOpener({this.result = false});

  final bool result;
  int opened = 0;

  @override
  Future<bool> open() async {
    opened++;
    return result;
  }
}
