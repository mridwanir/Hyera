import 'package:dio/dio.dart';

import '../config/app_config.dart';
import 'api_failure.dart';
import 'ids.dart';

/// Kunci `RequestOptions.extra` untuk Idempotency-Key per pesan.
const idempotencyKeyExtra = 'idempotency_key';

/// Path POST yang wajib membawa `Idempotency-Key`.
const idempotentPaths = {'/api/v1/messages'};

/// Membuat [Dio] untuk API HYERA. Tidak ada `badCertificateCallback`
/// (TLS tidak pernah di-bypass) dan tidak ada interceptor logging.
Dio buildHyeraDio(AppConfig config, {HttpClientAdapter? adapter}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      // Body dibaca sebagai teks lalu di-decode sendiri, agar JSON rusak
      // menjadi ApiFailure terkontrol, bukan exception transformer.
      responseType: ResponseType.plain,
      headers: {'Accept': 'application/json'},
    ),
  );
  if (adapter != null) dio.httpClientAdapter = adapter;
  dio.interceptors.addAll([
    CorrelationIdInterceptor(),
    IdempotencyKeyInterceptor(),
    ErrorRedactionInterceptor(),
  ]);
  return dio;
}

/// Menambah `X-Correlation-ID` unik pada setiap request.
class CorrelationIdInterceptor extends Interceptor {
  CorrelationIdInterceptor({String Function()? idFactory})
    : _idFactory = idFactory ?? newCorrelationId;

  final String Function() _idFactory;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers[ApiFailure.correlationHeader] = _idFactory();
    handler.next(options);
  }
}

/// Memasang `Idempotency-Key` dari `extra`; menolak submit pesan tanpa key.
class IdempotencyKeyInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final key = options.extra[idempotencyKeyExtra];
    if (key is String && key.isNotEmpty) {
      options.headers['Idempotency-Key'] = key;
    } else if (options.method == 'POST' &&
        idempotentPaths.contains(options.path)) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: ApiFailure.fromCode(ApiErrorCode.clientError),
        ),
      );
      return;
    }
    handler.next(options);
  }
}

/// Mengganti setiap error dengan [ApiFailure] teredaksi dan membuang body
/// respons mentah agar tidak bocor ke log atau UI.
class ErrorRedactionInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    handler.next(
      DioException(
        requestOptions: err.requestOptions,
        type: err.type,
        error: ApiFailure.fromDioException(err),
      ),
    );
  }
}
