import 'models.dart';

/// Satu-satunya pintu UI ke backend HYERA. Implementasi dipilih lewat
/// provider (mock atau HTTP); UI tidak tahu bedanya.
///
/// Semua metode melempar `ApiFailure` (teredaksi) bila gagal. Endpoint
/// ber-auth memakai token dari `TokenStore`; repository tidak menyimpan
/// token sendiri.
abstract interface class HyeraRepository {
  /// Publik.
  Future<HealthStatus> health();

  /// Publik. Menukar kode pairing sekali pakai dengan token sesi.
  Future<EnrollResult> enroll(EnrollRequest request);

  /// Ber-auth.
  Future<Me> me();

  /// Ber-auth. Mencabut perangkat ini di server.
  Future<LogoutResult> logout();

  /// Ber-auth. [SubmitMessageRequest.clientMessageId] dipakai sebagai
  /// `Idempotency-Key`: kirim ulang dengan key sama tidak menggandakan pesan.
  Future<JobAccepted> submitMessage(SubmitMessageRequest request);

  /// Ber-auth.
  Future<Job> getJob(String jobId);

  /// Ber-auth. Hanya berhenti menunggu; aksi yang sudah berjalan di Core
  /// mungkin tetap terjadi (gateway-v0.2-design.md §4.3). Idempoten.
  Future<CancelResult> cancelJob(String jobId);

  /// Ber-auth. Riwayat `personal-default`, terbaru dulu. [before] adalah
  /// kursor opak dari [MessagePage.nextCursor].
  Future<MessagePage> listMessages({int limit = 30, String? before});
}
