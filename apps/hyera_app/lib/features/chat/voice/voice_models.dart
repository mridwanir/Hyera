/// Batas voice note (D9). Batas 2 menit adalah batas sisi App; gateway hanya
/// menolak durasi di atas 120000 ms (§4.4a R1).
abstract final class VoiceLimits {
  static const maxDurationMs = 120000;
  static const minDurationMs = 1000;

  /// Pengumuman "10 detik lagi".
  static const warnAtMs = 110000;

  /// Interval timer perekam; durasi dihitung dari tik, bukan jam dinding,
  /// supaya deterministik di test.
  static const tickMs = 100;

  /// MIME dan nama berkas rekaman (m4a/AAC, §4.1 gateway).
  static const mime = 'audio/mp4';
  static const fileName = 'Pesan suara.m4a';
}

/// Salinan rekaman di cache App yang menunggu didengar ulang atau dikirim.
class VoiceDraft {
  const VoiceDraft({
    required this.path,
    required this.durationMs,
    required this.size,
    this.interrupted = false,
  });

  final String path;

  /// 1..120000.
  final int durationMs;
  final int size;

  /// Rekaman berhenti sendiri (telepon, App ke belakang, mikrofon direbut).
  final bool interrupted;
}

enum VoicePhase { idle, recording, review }

/// Alasan rekaman tidak dimulai.
enum VoiceStartResult {
  started,

  /// Izin ditolak; owner boleh mencoba lagi.
  denied,

  /// Sistem tidak lagi menampilkan dialog izin (ditolak permanen).
  permanentlyDenied,

  /// Mikrofon tidak bisa dipakai (direbut aplikasi lain, galat perangkat).
  unavailable,
}

/// Hasil menekan Selesai.
enum VoiceStopResult { review, tooShort, failed }

/// `m:ss` dari milidetik (dibulatkan ke bawah): 0:07, 1:50, 2:00.
String formatVoiceDuration(int ms) {
  final total = ms < 0 ? 0 : ms ~/ 1000;
  final m = total ~/ 60;
  final s = total % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// Copy D9.
abstract final class VoiceCopy {
  static const record = 'Rekam pesan suara';
  static const recording = 'Merekam';
  static const cancel = 'Batal';
  static const finish = 'Selesai';
  static const delete = 'Hapus';
  static const send = 'Kirim';
  static const play = 'Putar';
  static const pause = 'Jeda';
  static const tenSecondsLeft = '10 detik lagi';
  static const tooShort = 'Rekaman terlalu singkat';
  static const stopped = 'Rekaman terhenti';
  static const reachedMax =
      'Batas 2 menit tercapai. Dengarkan dulu, lalu kirim.';
  static const permissionNeeded = 'Izin mikrofon diperlukan untuk merekam';
  static const micUnavailable = 'Mikrofon sedang dipakai aplikasi lain.';
  static const explainTitle = 'Izin mikrofon';
  static const explainBody =
      'HYERA hanya merekam setelah kamu mengetuk tombol rekam, dan berhenti '
      'saat kamu mengetuk Selesai. Rekaman dikirim ke server HYERA-mu hanya '
      'setelah kamu menekan Kirim.';
  static const explainContinue = 'Lanjut';
  static const settingsTitle = 'Izin mikrofon dimatikan';
  static const settingsBody =
      'Aktifkan izin Mikrofon untuk HYERA di Pengaturan HP, lalu rekam lagi.';
  static const settingsOpen = 'Buka Pengaturan HP';
  static const settingsManual =
      'Buka Pengaturan HP → Aplikasi → HYERA → Izin → Mikrofon.';
  static const privacy =
      'Rekaman dikirim ke server HYERA-mu setelah kamu menekan Kirim.';
  static const voiceNote = 'Voice note';
  static const transcriptLabel = 'Transkrip';
  static const copyTranscript = 'Salin transkrip';
  static const transcriptCopied = 'Transkrip disalin.';
  static const unavailablePlayback = 'Rekaman tidak bisa diputar.';

  static String timer(int elapsedMs) =>
      '${formatVoiceDuration(elapsedMs)} / 2:00';

  static String recordingSemantics(int elapsedMs) =>
      'Merekam, ${formatVoiceDuration(elapsedMs)} dari 2:00';

  /// Teks bubble: "Voice note · 0:07" (tanpa durasi: "Voice note").
  static String bubbleTitle(int? durationMs) => durationMs == null
      ? voiceNote
      : '$voiceNote · ${formatVoiceDuration(durationMs)}';

  static String bubbleSemantics(int? durationMs) => durationMs == null
      ? voiceNote
      : '$voiceNote, durasi ${formatVoiceDuration(durationMs)}';

  static String transcript(String text) => '$transcriptLabel: $text';
}
