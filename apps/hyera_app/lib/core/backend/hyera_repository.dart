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

  /// Ber-auth. Menitipkan satu berkas (byte mentah, §4.1). [idempotencyKey]
  /// memenuhi `^[A-Za-z0-9_-]{8,64}$`; mengulang dengan key dan isi sama
  /// menjawab `upload_id` yang sama. Memilih ulang berkas yang titipannya
  /// hilang wajib memakai key **baru** (R15). [onProgress] menerima byte
  /// terkirim dan total. Mengakhiri dengan `ApiFailure(cancelled)` bila
  /// [cancel] dibatalkan.
  Future<UploadedFile> uploadFile({
    required String idempotencyKey,
    required UploadSource source,
    void Function(int sent, int total)? onProgress,
    UploadCancelToken? cancel,
  });

  /// Ber-auth. Membuang titipan yang belum terikat ke pesan (R3). Idempoten;
  /// `409 upload_attached` bila sudah terikat.
  Future<void> deleteUpload(String uploadId);
}
