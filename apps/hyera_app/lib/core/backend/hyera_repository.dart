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
  /// Hanya mock di app-v0.1.3 (gateway-v0.2.0 belum ada).
  Future<JobAccepted> submitMessage(SubmitMessageRequest request);

  /// Ber-auth. Hanya mock di app-v0.1.3.
  Future<Job> getJob(String jobId);
}
