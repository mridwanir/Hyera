import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

/// Hasil meminta izin mikrofon.
enum MicPermission { granted, denied, permanentlyDenied }

/// Antarmuka tipis perekam supaya controller diuji dengan perekam tiruan;
/// implementasi sungguhan hanya membungkus paket `record`.
abstract interface class VoiceRecorder {
  /// Izin sudah ada (tanpa menampilkan dialog).
  Future<bool> hasPermission();

  /// Meminta izin bila belum ada. Dipanggil hanya setelah owner mengetuk mic.
  Future<MicPermission> requestPermission();

  /// Mulai merekam m4a/AAC ke [path]. Melempar bila mikrofon tidak bisa dipakai.
  Future<void> start(String path);

  /// Berhenti dan mengembalikan jalur berkas (atau `null` bila gagal).
  Future<String?> stop();

  /// Berhenti dan membuang berkas.
  Future<void> cancel();

  /// Amplitudo nyata 0..1 (dari dBFS), bukan gelombang buatan.
  Stream<double> amplitude();

  /// Terjadi **tanpa** diminta owner: perekam dijeda sistem (telepon, mikrofon
  /// direbut).
  Stream<void> interruptions();

  Future<void> dispose();
}

/// Izin yang ditolak dua kali berturut-turut tidak lagi menampilkan dialog:
/// jawaban `false` yang kembali lebih cepat dari ini berarti dialog tidak
/// muncul. API `record` tidak membedakan "ditolak" dari "ditolak permanen".
const permissionQuickDenyMs = 400;

class RecordPackageRecorder implements VoiceRecorder {
  RecordPackageRecorder({AudioRecorder? recorder, DateTime Function()? now})
    : _injected = recorder,
      _now = now ?? DateTime.now;

  final AudioRecorder? _injected;

  /// Dibuat saat pertama dipakai: membuka Chat tidak menyentuh plugin
  /// mikrofon sama sekali (hanya ketukan owner yang melakukannya).
  AudioRecorder? _made;
  AudioRecorder get _rec => _made ??= _injected ?? AudioRecorder();
  final DateTime Function() _now;
  bool _stoppingByUs = false;

  @override
  Future<bool> hasPermission() => _rec.hasPermission(request: false);

  @override
  Future<MicPermission> requestPermission() async {
    final started = _now();
    final granted = await _rec.hasPermission();
    if (granted) return MicPermission.granted;
    final took = _now().difference(started).inMilliseconds;
    return took < permissionQuickDenyMs
        ? MicPermission.permanentlyDenied
        : MicPermission.denied;
  }

  @override
  Future<void> start(String path) async {
    await Directory(File(path).parent.path).create(recursive: true);
    _stoppingByUs = false;
    await _rec.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        // Ucapan: mono 64 kb/s ≈ 1 MB per 2 menit, jauh di bawah 20 MB.
        bitRate: 64000,
        sampleRate: 44100,
        numChannels: 1,
        audioInterruption: AudioInterruptionMode.pause,
      ),
      path: path,
    );
  }

  @override
  Future<String?> stop() async {
    _stoppingByUs = true;
    return _rec.stop();
  }

  @override
  Future<void> cancel() async {
    _stoppingByUs = true;
    await _rec.cancel();
  }

  @override
  Stream<double> amplitude() => _rec
      .onAmplitudeChanged(const Duration(milliseconds: 100))
      .map((a) => ((a.current + 50) / 50).clamp(0.0, 1.0).toDouble());

  @override
  Stream<void> interruptions() => _rec
      .onStateChanged()
      .where((s) => s == RecordState.pause && !_stoppingByUs)
      .map((_) {});

  @override
  Future<void> dispose() async {
    final made = _made;
    if (made == null) return;
    try {
      await made.dispose();
    } on Object {
      // Plugin tidak tersedia (test) atau sudah dilepas.
    }
  }
}

final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final recorder = RecordPackageRecorder();
  ref.onDispose(() => unawaited(recorder.dispose()));
  return recorder;
});

/// Membuka halaman izin App di Pengaturan HP. Lewat `MethodChannel` yang
/// sama dengan menu Bagikan; bila sisi native belum menyediakannya,
/// mengembalikan `false` dan UI menampilkan jalur manual.
abstract interface class AppSettingsOpener {
  Future<bool> open();
}

class ChannelAppSettingsOpener implements AppSettingsOpener {
  ChannelAppSettingsOpener([MethodChannel? channel])
    : _channel = channel ?? const MethodChannel('id.my.hyera/share');

  final MethodChannel _channel;

  @override
  Future<bool> open() async {
    try {
      return await _channel.invokeMethod<bool>('openAppSettings') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

final appSettingsOpenerProvider = Provider<AppSettingsOpener>(
  (ref) => ChannelAppSettingsOpener(),
);
