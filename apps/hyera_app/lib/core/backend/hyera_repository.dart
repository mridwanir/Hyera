import 'models.dart';

/// Satu-satunya pintu UI ke backend HYERA. Implementasi dipilih lewat
/// provider (mock atau HTTP); UI tidak tahu bedanya.
///
/// Semua metode melempar `ApiFailure` (teredaksi) bila gagal.
abstract interface class HyeraRepository {
  Future<HealthStatus> health();

  Future<Me> me();

  /// Mengirim pesan. [SubmitMessageRequest.clientMessageId] dipakai sebagai
  /// `Idempotency-Key`: kirim ulang dengan key sama tidak menggandakan pesan.
  Future<JobAccepted> submitMessage(SubmitMessageRequest request);

  Future<Job> getJob(String jobId);
}
