import '../api/api_failure.dart';
import '../backend/hyera_repository.dart';
import '../backend/models.dart';

/// Membungkus repository: `401 unauthorized` pada endpoint ber-auth memanggil
/// [onUnauthorized] (hapus token lokal → kembali ke Pairing). Tidak ada
/// retry otomatis; error tetap diteruskan ke pemanggil.
class SessionAwareRepository implements HyeraRepository {
  SessionAwareRepository(this._inner, {required this.onUnauthorized});

  final HyeraRepository _inner;
  final Future<void> Function() onUnauthorized;

  @override
  Future<HealthStatus> health() => _inner.health();

  @override
  Future<EnrollResult> enroll(EnrollRequest request) => _inner.enroll(request);

  @override
  Future<Me> me() => _guard(_inner.me);

  @override
  Future<LogoutResult> logout() => _guard(_inner.logout);

  @override
  Future<JobAccepted> submitMessage(SubmitMessageRequest request) =>
      _guard(() => _inner.submitMessage(request));

  @override
  Future<Job> getJob(String jobId) => _guard(() => _inner.getJob(jobId));

  @override
  Future<CancelResult> cancelJob(String jobId) =>
      _guard(() => _inner.cancelJob(jobId));

  @override
  Future<MessagePage> listMessages({int limit = 30, String? before}) =>
      _guard(() => _inner.listMessages(limit: limit, before: before));

  @override
  Future<UploadedFile> uploadFile({
    required String idempotencyKey,
    required UploadSource source,
    void Function(int sent, int total)? onProgress,
    UploadCancelToken? cancel,
  }) => _guard(
    () => _inner.uploadFile(
      idempotencyKey: idempotencyKey,
      source: source,
      onProgress: onProgress,
      cancel: cancel,
    ),
  );

  @override
  Future<void> deleteUpload(String uploadId) =>
      _guard(() => _inner.deleteUpload(uploadId));

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiFailure catch (f) {
      if (f.code == ApiErrorCode.unauthorized) await onUnauthorized();
      rethrow;
    }
  }
}
