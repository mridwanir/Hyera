import 'package:hyera_app/core/backend/hyera_repository.dart';
import 'package:hyera_app/core/backend/models.dart';

/// Meneruskan ke repository asli sambil mencatat nama tiap panggilan.
class CountingRepository implements HyeraRepository {
  CountingRepository(this._inner);

  final HyeraRepository _inner;
  final calls = <String>[];

  T _log<T>(String name, T value) {
    calls.add(name);
    return value;
  }

  @override
  Future<HealthStatus> health() => _log('health', _inner.health());
  @override
  Future<EnrollResult> enroll(EnrollRequest request) =>
      _log('enroll', _inner.enroll(request));
  @override
  Future<Me> me() => _log('me', _inner.me());
  @override
  Future<LogoutResult> logout() => _log('logout', _inner.logout());
  @override
  Future<JobAccepted> submitMessage(SubmitMessageRequest request) =>
      _log('submitMessage', _inner.submitMessage(request));
  @override
  Future<Job> getJob(String jobId) => _log('getJob', _inner.getJob(jobId));
  @override
  Future<CancelResult> cancelJob(String jobId) =>
      _log('cancelJob', _inner.cancelJob(jobId));
  @override
  Future<MessagePage> listMessages({int limit = 30, String? before}) =>
      _log('listMessages', _inner.listMessages(limit: limit, before: before));
  @override
  Future<UploadedFile> uploadFile({
    required String idempotencyKey,
    required UploadSource source,
    void Function(int sent, int total)? onProgress,
    UploadCancelToken? cancel,
  }) => _log(
    'uploadFile',
    _inner.uploadFile(
      idempotencyKey: idempotencyKey,
      source: source,
      onProgress: onProgress,
      cancel: cancel,
    ),
  );
  @override
  Future<void> deleteUpload(String uploadId) =>
      _log('deleteUpload', _inner.deleteUpload(uploadId));
}
