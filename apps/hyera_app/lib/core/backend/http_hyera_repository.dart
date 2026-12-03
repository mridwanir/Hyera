import 'dart:convert';

import 'package:dio/dio.dart';

import '../api/api_failure.dart';
import '../api/dio_client.dart';
import 'hyera_repository.dart';
import 'models.dart';

/// Implementasi HTTP `/api/v1`. Di app-v0.1.2 **belum dipakai** aplikasi
/// (belum ada gateway); hanya diuji dengan adapter palsu di contract test.
class HttpHyeraRepository implements HyeraRepository {
  HttpHyeraRepository(this._dio);

  final Dio _dio;

  @override
  Future<HealthStatus> health() =>
      _get('/api/v1/health', HealthStatus.fromJson);

  @override
  Future<Me> me() => _get('/api/v1/me', Me.fromJson);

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
