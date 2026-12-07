import 'dart:convert';

import 'package:dio/dio.dart';

import '../api/api_failure.dart';
import '../api/dio_client.dart';
import 'hyera_repository.dart';
import 'models.dart';

/// Implementasi HTTP `/api/v1` untuk gateway HYERA (gateway-v0.1-design.md).
/// Token dipasang oleh `AuthInterceptor`, bukan oleh repository ini.
class HttpHyeraRepository implements HyeraRepository {
  HttpHyeraRepository(this._dio);

  final Dio _dio;

  @override
  Future<HealthStatus> health() =>
      _get('/api/v1/health', HealthStatus.fromJson);

  @override
  Future<EnrollResult> enroll(EnrollRequest request) => _send(
    () => _dio.post<String>(
      '/api/v1/auth/enroll',
      data: request.toJson(),
      options: Options(contentType: Headers.jsonContentType),
    ),
    EnrollResult.fromJson,
  );

  @override
  Future<Me> me() => _get('/api/v1/me', Me.fromJson);

  @override
  Future<LogoutResult> logout() => _send(
    () => _dio.post<String>('/api/v1/auth/logout'),
    LogoutResult.fromJson,
  );

  @override
  Future<JobAccepted> submitMessage(SubmitMessageRequest request) => _send(
    () => _dio.post<String>(
      '/api/v1/messages',
      data: request.toJson(),
      options: Options(
        contentType: Headers.jsonContentType,
        extra: {idempotencyKeyExtra: request.clientMessageId},
      ),
    ),
    JobAccepted.fromJson,
  );

  @override
  Future<Job> getJob(String jobId) =>
      _get('/api/v1/jobs/${Uri.encodeComponent(jobId)}', Job.fromJson);

  @override
  Future<CancelResult> cancelJob(String jobId) => _send(
    () =>
        _dio.post<String>('/api/v1/jobs/${Uri.encodeComponent(jobId)}/cancel'),
    CancelResult.fromJson,
  );

  @override
  Future<MessagePage> listMessages({int limit = 30, String? before}) => _send(
    () => _dio.get<String>(
      '/api/v1/conversations/personal-default/messages',
      queryParameters: {'limit': limit.clamp(1, 50), 'before': ?before},
    ),
    MessagePage.fromJson,
  );

  Future<T> _get<T>(String path, T Function(Map<String, Object?>) parse) =>
      _send(() => _dio.get<String>(path), parse);

  Future<T> _send<T>(
    Future<Response<String>> Function() call,
    T Function(Map<String, Object?>) parse,
  ) async {
    final Response<String> response;
    try {
      response = await call();
    } on DioException catch (e) {
      throw ApiFailure.fromDioException(e);
    }
    final corr = response.requestOptions.headers[ApiFailure.correlationHeader];
    final correlationId = corr is String ? corr : null;
    final Object? decoded;
    try {
      decoded = jsonDecode(response.data ?? '');
    } on FormatException {
      throw ApiFailure.invalidResponse(correlationId: correlationId);
    }
    if (decoded is! Map<String, Object?>) {
      throw ApiFailure.invalidResponse(correlationId: correlationId);
    }
    try {
      return parse(decoded);
    } on ApiFailure catch (f) {
      throw ApiFailure(
        code: f.code,
        safeMessage: f.safeMessage,
        correlationId: correlationId,
      );
    }
  }
}
