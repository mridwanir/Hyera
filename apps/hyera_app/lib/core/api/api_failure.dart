import 'dart:convert';

import 'package:dio/dio.dart';

/// Kode error sisi client. Sebagian dipetakan dari status HTTP
/// (versioning.md §15.4), sebagian dari kegagalan transport/kontrak.
abstract final class ApiErrorCode {
  static const networkUnavailable = 'network_unavailable';
  static const timeout = 'timeout';
  static const tlsError = 'tls_error';
  static const cancelled = 'cancelled';
  static const unauthorized = 'unauthorized';
  static const pairingInvalid = 'pairing_invalid';
  static const deviceLimit = 'device_limit';
  static const forbidden = 'forbidden';
  static const notFound = 'not_found';
  static const conflict = 'conflict';
  static const payloadTooLarge = 'payload_too_large';
  static const invalidRequest = 'invalid_request';
  static const rateLimited = 'rate_limited';
  static const serverError = 'server_error';
  static const invalidResponse = 'invalid_response';
  static const unsupportedContractVersion = 'unsupported_contract_version';
  static const clientError = 'client_error';
  // gateway-v0.2-design.md §4.6 / §4.7 Revisi 1.
  static const idempotencyConflict = 'idempotency_conflict';
  static const chatUnavailable = 'chat_unavailable';
  // gateway-v0.3-design.md §4.4a–§4.4c (lampiran).
  static const unsupportedMediaType = 'unsupported_media_type';
  static const uploadsUnavailable = 'uploads_unavailable';
  static const uploadExpired = 'upload_expired';
  static const uploadAttached = 'upload_attached';
  // Kode di dalam `job.error.code` (bukan status HTTP).
  static const coreUnavailable = 'core_unavailable';
  static const jobTimeout = 'job_timeout';
  static const coreError = 'core_error';
  // Finance baca-saja (gateway-v0.4.0).
  static const readTimeout = 'read_timeout';
  static const readUnavailable = 'read_unavailable';
  static const staleCursor = 'stale_cursor';
  static const featureDisabled = 'feature_disabled';
  static const invalidPeriod = 'invalid_period';
  static const unknown = 'unknown';
}

/// Kegagalan API yang **sudah diredaksi**: hanya kode, pesan aman untuk
/// pengguna, correlation ID, dan apakah boleh dicoba ulang. Tidak pernah
/// menyimpan body respons, URL, header, token, atau stacktrace.
class ApiFailure implements Exception {
  const ApiFailure({
    required this.code,
    required this.safeMessage,
    this.correlationId,
    this.retryable = false,
    this.httpStatus,
    this.retryAfter,
  });

  factory ApiFailure.invalidResponse({String? correlationId}) => ApiFailure(
    code: ApiErrorCode.invalidResponse,
    safeMessage: _messages[ApiErrorCode.invalidResponse]!,
    correlationId: correlationId,
  );

  factory ApiFailure.unsupportedContract({String? correlationId}) => ApiFailure(
    code: ApiErrorCode.unsupportedContractVersion,
    safeMessage: _messages[ApiErrorCode.unsupportedContractVersion]!,
    correlationId: correlationId,
  );

  factory ApiFailure.fromCode(
    String code, {
    String? correlationId,
    bool? retryable,
    int? httpStatus,
  }) => ApiFailure(
    code: code,
    safeMessage: _messages[code] ?? _messages[ApiErrorCode.unknown]!,
    correlationId: correlationId,
    retryable: retryable ?? _retryableByDefault.contains(code),
    httpStatus: httpStatus,
  );

  /// Memetakan [DioException] ke [ApiFailure] tanpa membawa detail mentah.
  factory ApiFailure.fromDioException(DioException e) {
    final existing = e.error;
    if (existing is ApiFailure) return existing;
    final correlationId = e.requestOptions.headers[correlationHeader];
    final corr = correlationId is String ? correlationId : null;
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiFailure.fromCode(ApiErrorCode.timeout, correlationId: corr);
      case DioExceptionType.connectionError:
        return ApiFailure.fromCode(
          ApiErrorCode.networkUnavailable,
          correlationId: corr,
        );
      case DioExceptionType.badCertificate:
        return ApiFailure.fromCode(ApiErrorCode.tlsError, correlationId: corr);
      case DioExceptionType.cancel:
        return ApiFailure.fromCode(ApiErrorCode.cancelled, correlationId: corr);
      case DioExceptionType.badResponse:
        final response = e.response;
        return ApiFailure.fromHttpError(
          response?.statusCode ?? 0,
          response?.data,
          requestCorrelationId: corr,
          retryAfterHeader: response?.headers.value('retry-after'),
        );
      case DioExceptionType.unknown:
        return ApiFailure.fromCode(
          ApiErrorCode.networkUnavailable,
          correlationId: corr,
        );
    }
  }

  /// Memetakan respons non-2xx. Body error yang valid
  /// (`{code, safe_message, correlation_id, retryable}`) dipakai; body lain
  /// (HTML, stacktrace, JSON rusak) diabaikan seluruhnya. `code` dari server
  /// dipakai hanya bila termasuk kode yang dikenal client.
  factory ApiFailure.fromHttpError(
    int status,
    Object? body, {
    String? requestCorrelationId,
    String? retryAfterHeader,
  }) {
    final parsed = _parseErrorBody(body);
    final serverCode = parsed?['code'];
    final code = serverCode is String && _serverCodes.contains(serverCode)
        ? serverCode
        : _codeForStatus(status);
    final serverMessage = parsed?['safe_message'];
    final serverCorr = parsed?['correlation_id'];
    final serverRetryable = parsed?['retryable'];
    return ApiFailure(
      code: code,
      safeMessage: serverMessage is String && _isDisplayable(serverMessage)
          ? serverMessage
          : _messages[code]!,
      correlationId: serverCorr is String && serverCorr.length <= 128
          ? serverCorr
          : requestCorrelationId,
      retryable: serverRetryable is bool
          ? serverRetryable
          : _retryableByDefault.contains(code),
      httpStatus: status,
      retryAfter: _parseRetryAfter(retryAfterHeader),
    );
  }

  static const correlationHeader = 'X-Correlation-ID';

  final String code;
  final String safeMessage;
  final String? correlationId;
  final bool retryable;
  final int? httpStatus;

  /// Dari header `Retry-After` (detik) pada `429`, bila ada.
  final Duration? retryAfter;

  static Duration? _parseRetryAfter(String? header) {
    final seconds = int.tryParse(header?.trim() ?? '');
    if (seconds == null || seconds < 0 || seconds > 86400) return null;
    return Duration(seconds: seconds);
  }

  /// Kode server yang dikenal client (gateway-v0.1-design.md §6).
  static const _serverCodes = {
    ApiErrorCode.unauthorized,
    ApiErrorCode.pairingInvalid,
    ApiErrorCode.deviceLimit,
    ApiErrorCode.invalidRequest,
    ApiErrorCode.payloadTooLarge,
    ApiErrorCode.rateLimited,
    ApiErrorCode.notFound,
    ApiErrorCode.serverError,
    ApiErrorCode.idempotencyConflict,
    ApiErrorCode.chatUnavailable,
    ApiErrorCode.unsupportedMediaType,
    ApiErrorCode.uploadsUnavailable,
    ApiErrorCode.uploadExpired,
    ApiErrorCode.uploadAttached,
    ApiErrorCode.readTimeout,
    ApiErrorCode.readUnavailable,
    ApiErrorCode.staleCursor,
    ApiErrorCode.featureDisabled,
    ApiErrorCode.invalidPeriod,
  };

  static String _codeForStatus(int status) => switch (status) {
    401 => ApiErrorCode.unauthorized,
    403 => ApiErrorCode.forbidden,
    404 => ApiErrorCode.notFound,
    409 => ApiErrorCode.conflict,
    410 => ApiErrorCode.uploadExpired,
    413 => ApiErrorCode.payloadTooLarge,
    415 => ApiErrorCode.unsupportedMediaType,
    422 || 400 => ApiErrorCode.invalidRequest,
    429 => ApiErrorCode.rateLimited,
    >= 500 && < 600 => ApiErrorCode.serverError,
    _ => ApiErrorCode.unknown,
  };

  static Map<String, Object?>? _parseErrorBody(Object? body) {
    try {
      final decoded = body is String ? jsonDecode(body) : body;
      if (decoded is Map<String, Object?>) return decoded;
    } on FormatException {
      return null;
    }
    return null;
  }

  static bool _isDisplayable(String s) =>
      s.isNotEmpty && s.length <= 200 && !s.contains('\n');

  static const _retryableByDefault = {
    ApiErrorCode.networkUnavailable,
    ApiErrorCode.timeout,
    ApiErrorCode.rateLimited,
    ApiErrorCode.serverError,
    ApiErrorCode.uploadsUnavailable,
    ApiErrorCode.readTimeout,
    ApiErrorCode.readUnavailable,
  };

  static const Map<String, String> _messages = {
    ApiErrorCode.networkUnavailable:
        'Tidak dapat terhubung. Periksa koneksi lalu coba lagi.',
    ApiErrorCode.timeout: 'Server terlalu lama merespons. Coba lagi.',
    ApiErrorCode.tlsError: 'Koneksi aman tidak dapat diverifikasi.',
    ApiErrorCode.cancelled: 'Permintaan dibatalkan.',
    ApiErrorCode.unauthorized:
        'Sesi berakhir atau perangkat dicabut. Silakan pairing ulang.',
    ApiErrorCode.pairingInvalid:
        'Kode pairing tidak valid, kedaluwarsa, atau sudah dipakai.',
    ApiErrorCode.deviceLimit:
        'Sudah ada 2 perangkat terdaftar. Cabut salah satu lewat CLI server, '
        'lalu coba lagi.',
    ApiErrorCode.forbidden: 'Akses ke data ini tidak diizinkan.',
    ApiErrorCode.notFound: 'Data tidak ditemukan.',
    ApiErrorCode.conflict:
        'Permintaan bentrok dengan permintaan sebelumnya yang memakai ID sama.',
    ApiErrorCode.payloadTooLarge: 'Pesan terlalu besar.',
    ApiErrorCode.invalidRequest: 'Permintaan tidak valid.',
    ApiErrorCode.rateLimited: 'Terlalu banyak permintaan. Tunggu sebentar.',
    ApiErrorCode.serverError: 'Layanan HYERA sedang bermasalah. Coba lagi.',
    ApiErrorCode.invalidResponse:
        'Respons server tidak dapat dibaca. Tidak ada data yang ditampilkan.',
    ApiErrorCode.unsupportedContractVersion:
        'Versi aplikasi tidak cocok dengan server. Perbarui aplikasi.',
    ApiErrorCode.idempotencyConflict:
        'ID pesan sudah dipakai untuk isi yang berbeda.',
    ApiErrorCode.chatUnavailable: 'Chat belum tersedia.',
    ApiErrorCode.unsupportedMediaType:
        'Jenis berkas tidak didukung atau isinya tidak sesuai.',
    ApiErrorCode.uploadsUnavailable: 'Pengiriman berkas belum tersedia.',
    ApiErrorCode.uploadExpired:
        'Berkas sudah kedaluwarsa. Pilih ulang berkasnya.',
    ApiErrorCode.uploadAttached: 'Berkas sudah dipakai di pesan lain.',
    ApiErrorCode.coreUnavailable:
        'HYERA belum dapat menerima pesan. Coba lagi nanti.',
    ApiErrorCode.jobTimeout:
        'Waktu pemrosesan habis. Hasil tidak pasti; periksa riwayat.',
    ApiErrorCode.coreError: 'HYERA gagal memproses pesan.',
    ApiErrorCode.clientError: 'Terjadi kesalahan di aplikasi.',
    ApiErrorCode.readTimeout: 'Pembacaan data terlalu lama. Coba lagi.',
    ApiErrorCode.readUnavailable: 'Data belum dapat dibaca. Coba lagi nanti.',
    ApiErrorCode.staleCursor: 'Data sudah berubah. Muat ulang dari awal.',
    ApiErrorCode.featureDisabled: 'Fitur ini belum tersedia.',
    ApiErrorCode.invalidPeriod: 'Periode tidak valid.',
    ApiErrorCode.unknown: 'Terjadi kesalahan. Coba lagi.',
  };

  /// Sengaja tidak memuat detail selain kode dan correlation ID.
  @override
  String toString() => 'ApiFailure($code, correlation_id: $correlationId)';
}
