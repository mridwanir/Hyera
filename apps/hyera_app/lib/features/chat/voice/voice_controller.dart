import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/models.dart';
import '../../../core/session/session_controller.dart';
import '../attachments/attachment_models.dart';
import '../attachments/attachment_tray.dart';
import 'voice_models.dart';
import 'voice_recorder.dart';

/// Keadaan perekam di kotak tulis (D9).
class VoiceState {
  const VoiceState({
    this.phase = VoicePhase.idle,
    this.elapsedMs = 0,
    this.levels = const [],
    this.draft,
    this.notice,
    this.warned = false,
  });

  final VoicePhase phase;
  final int elapsedMs;

  /// Amplitudo nyata terbaru (0..1) untuk gelombang. Kosong = tidak ada
  /// gelombang (tidak pernah dibuat-buat).
  final List<double> levels;
  final VoiceDraft? draft;

  /// Keterangan di Dengar ulang ("Rekaman terhenti", batas 2 menit).
  final String? notice;

  /// Pengumuman "10 detik lagi" sudah muncul.
  final bool warned;

  bool get recording => phase == VoicePhase.recording;
  bool get inReview => phase == VoicePhase.review;
  bool get active => phase != VoicePhase.idle;

  VoiceState copyWith({
    VoicePhase? phase,
    int? elapsedMs,
    List<double>? levels,
    VoiceDraft? draft,
    bool clearDraft = false,
    String? notice,
    bool clearNotice = false,
    bool? warned,
  }) => VoiceState(
    phase: phase ?? this.phase,
    elapsedMs: elapsedMs ?? this.elapsedMs,
    levels: levels ?? this.levels,
    draft: clearDraft ? null : draft ?? this.draft,
    notice: clearNotice ? null : notice ?? this.notice,
    warned: warned ?? this.warned,
  );
}

/// Banyak batang gelombang yang disimpan.
const voiceLevelCount = 32;

/// Merekam hanya setelah owner mengetuk mic; tidak ada perekaman di latar
/// belakang (App ke belakang → rekaman berhenti dan disimpan). Berkas ada di
/// folder lampiran App sehingga ikut dihapus saat dikirim, dibuang, atau App
/// dimulai ulang.
class VoiceController extends Notifier<VoiceState> {
  Timer? _timer;
  StreamSubscription<double>? _levelSub;
  StreamSubscription<void>? _interruptSub;
  String? _path;
  bool _finishing = false;
  bool _recording = false;

  @override
  VoiceState build() {
    // `Ref` dan `state` tidak boleh dipakai di dalam onDispose: perekam
    // diambil di sini dan keadaan direkam di field biasa.
    final recorder = ref.read(voiceRecorderProvider);
    ref
      ..listen(sessionProvider.select((s) => s.status), (_, next) {
        if (next == SessionStatus.signedOut) unawaited(discard());
      })
      ..onDispose(() {
        _stopTimers();
        final path = _path;
        if (_recording) unawaited(recorder.cancel());
        if (path != null) unawaited(_deleteFile(path));
      });
    return const VoiceState();
  }

  VoiceRecorder get _recorder => ref.read(voiceRecorderProvider);

  // ---- Mulai ----

  /// Izin sudah ada (UI menampilkan penjelasan dulu bila belum).
  Future<bool> hasPermission() => _recorder.hasPermission();

  Future<VoiceStartResult> start() async {
    if (state.active) return VoiceStartResult.unavailable;
    final permission = await _recorder.requestPermission();
    if (!ref.mounted) return VoiceStartResult.unavailable;
    switch (permission) {
      case MicPermission.denied:
        return VoiceStartResult.denied;
      case MicPermission.permanentlyDenied:
        return VoiceStartResult.permanentlyDenied;
      case MicPermission.granted:
        break;
    }
    final root = ref.read(attachmentStoreProvider).root.path;
    final id = DateTime.now().microsecondsSinceEpoch.toRadixString(16);
    final path = '$root/voice-$id/${VoiceLimits.fileName}';
    try {
      await _recorder.start(path);
    } on Object {
      await _deleteFile(path);
      return VoiceStartResult.unavailable;
    }
    if (!ref.mounted) return VoiceStartResult.unavailable;
    _path = path;
    _finishing = false;
    _recording = true;
    state = const VoiceState(phase: VoicePhase.recording);
    _levelSub = _recorder.amplitude().listen(_onLevel, onError: (_) {});
    _interruptSub = _recorder.interruptions().listen(
      (_) => unawaited(interrupt()),
      onError: (_) {},
    );
    _timer = Timer.periodic(
      const Duration(milliseconds: VoiceLimits.tickMs),
      (_) => _tick(),
    );
    return VoiceStartResult.started;
  }

  void _onLevel(double level) {
    if (!state.recording) return;
    final next = [...state.levels, level];
    state = state.copyWith(
      levels: next.length > voiceLevelCount
          ? next.sublist(next.length - voiceLevelCount)
          : next,
    );
  }

  void _tick() {
    if (!state.recording) return;
    final elapsed = state.elapsedMs + VoiceLimits.tickMs;
    state = state.copyWith(
      elapsedMs: elapsed,
      warned: state.warned || elapsed >= VoiceLimits.warnAtMs,
    );
    if (elapsed >= VoiceLimits.maxDurationMs) {
      unawaited(_finish(reachedMax: true));
    }
  }

  // ---- Berhenti ----

  /// ■ Selesai.
  Future<VoiceStopResult> stop() => _finish();

  /// Terputus: telepon, App ke belakang, mikrofon direbut. Bagian yang
  /// sudah terekam disimpan.
  Future<void> interrupt() async {
    if (!state.recording) return;
    await _finish(interrupted: true);
  }

  Future<VoiceStopResult> _finish({
    bool interrupted = false,
    bool reachedMax = false,
  }) async {
    if (!state.recording || _finishing) return VoiceStopResult.failed;
    _finishing = true;
    _recording = false;
    _stopTimers();
    final elapsed = state.elapsedMs > VoiceLimits.maxDurationMs
        ? VoiceLimits.maxDurationMs
        : state.elapsedMs;
    String? path;
    try {
      path = await _recorder.stop();
    } on Object {
      path = null;
    }
    if (!ref.mounted) return VoiceStopResult.failed;
    path ??= _path;
    final size = path == null ? 0 : await _size(path);
    if (!ref.mounted) return VoiceStopResult.failed;
    if (path == null || size == 0) {
      if (path != null) await _deleteFile(path);
      _path = null;
      state = const VoiceState();
      return VoiceStopResult.failed;
    }
    if (elapsed < VoiceLimits.minDurationMs) {
      await _deleteFile(path);
      _path = null;
      state = const VoiceState();
      return VoiceStopResult.tooShort;
    }
    _path = path;
    state = VoiceState(
      phase: VoicePhase.review,
      elapsedMs: elapsed,
      draft: VoiceDraft(
        path: path,
        durationMs: elapsed,
        size: size,
        interrupted: interrupted,
      ),
      notice: interrupted
          ? VoiceCopy.stopped
          : reachedMax
          ? VoiceCopy.reachedMax
          : null,
    );
    return VoiceStopResult.review;
  }

  /// ✕ Batal saat merekam: berkas dibuang, tidak ada yang tersimpan.
  Future<void> cancel() async {
    if (!state.recording) return;
    _recording = false;
    _stopTimers();
    final path = _path;
    _path = null;
    try {
      await _recorder.cancel();
    } on Object {
      // Berkas tetap dihapus di bawah.
    }
    if (path != null) await _deleteFile(path);
    if (ref.mounted) state = const VoiceState();
  }

  // ---- Dengar ulang ----

  /// Hapus di Dengar ulang (atau keluar sesi): berkas dibuang.
  Future<void> discard() async {
    if (state.recording) {
      await cancel();
      return;
    }
    final path = state.draft?.path ?? _path;
    _path = null;
    state = const VoiceState();
    if (path != null) await _deleteFile(path);
  }

  /// Kirim: rekaman menjadi lampiran pesan; kepemilikan berkas pindah ke
  /// pesan (dihapus sesudah `202`, dibatalkan, atau dibuang). Draf teks tidak
  /// disentuh.
  PickedAttachment? takeForSend() {
    final draft = state.draft;
    if (draft == null || !state.inReview) return null;
    _path = null;
    state = const VoiceState();
    return PickedAttachment(
      id: 'voice-${draft.path.hashCode}',
      name: VoiceLimits.fileName,
      mime: VoiceLimits.mime,
      size: draft.size,
      kind: AttachmentKind.audio,
      path: draft.path,
      durationMs: draft.durationMs,
      isVoice: true,
    );
  }

  /// Batal saat mengunggah / "Kembalikan ke kotak tulis": rekaman kembali ke
  /// Dengar ulang. Bila sedang ada rekaman lain, salinan ini dibuang.
  Future<void> restore(PickedAttachment item) async {
    if (state.active) {
      await _deleteFile(item.path);
      return;
    }
    _path = item.path;
    state = VoiceState(
      phase: VoicePhase.review,
      elapsedMs: item.durationMs ?? 0,
      draft: VoiceDraft(
        path: item.path,
        durationMs: item.durationMs ?? VoiceLimits.minDurationMs,
        size: item.size,
      ),
    );
  }

  // ---- Bantu ----

  void _stopTimers() {
    _timer?.cancel();
    _timer = null;
    unawaited(_levelSub?.cancel());
    unawaited(_interruptSub?.cancel());
    _levelSub = null;
    _interruptSub = null;
  }

  Future<int> _size(String path) async {
    try {
      return await File(path).length();
    } on FileSystemException {
      return 0;
    }
  }

  /// Menghapus berkas dan folder `voice-<id>` miliknya.
  Future<void> _deleteFile(String path) async {
    try {
      final file = File(path);
      if (file.existsSync()) await file.delete();
      final dir = file.parent;
      if (dir.path.contains('voice-') && dir.existsSync()) {
        await dir.delete(recursive: true);
      }
    } on FileSystemException {
      // Disapu saat App dimulai ulang.
    }
  }
}

final voiceControllerProvider = NotifierProvider<VoiceController, VoiceState>(
  VoiceController.new,
);
