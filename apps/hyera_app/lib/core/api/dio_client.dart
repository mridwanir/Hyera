import 'package:dio/dio.dart';

import '../config/app_config.dart';
import 'api_failure.dart';
import 'ids.dart';
import 'token_store.dart';

/// Kunci `RequestOptions.extra` untuk Idempotency-Key per pesan.
const idempotencyKeyExtra = 'idempotency_key';

/// Path POST yang wajib membawa `Idempotency-Key`.
const idempotentPaths = {'/api/v1/messages'};

/// Path publik; semua path `/api/v1/` lain memerlukan Bearer token.
const publicPaths = {'/api/v1/health', '/api/v1/auth/enroll'};

bool isAuthenticatedPath(String path) =>
    path.startsWith('/api/v1/') && !publicPaths.contains(path);

/// Membuat [Dio] untuk API HYERA. Tidak ada `badCertificateCallback`
/// (TLS tidak pernah di-bypass) dan tidak ada interceptor logging.
Dio buildHyeraDio(
  AppConfig config, {
  required TokenStore tokenStore,
  HttpClientAdapter? adapter,
}) {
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
    AuthInterceptor(tokenStore: tokenStore, baseUrl: config.apiBaseUrl),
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

/// Memasang `Authorization: Bearer <token>` hanya untuk endpoint ber-auth
/// dan hanya bila tujuan request adalah origin base URL yang dikonfigurasi.
/// Endpoint ber-auth tanpa token ditolak sebelum request keluar.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required TokenStore tokenStore, required String baseUrl})
    : _tokenStore = tokenStore,
      _origin = Uri.parse(baseUrl).origin;

  final TokenStore _tokenStore;
  final String _origin;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers.remove('Authorization');
    final uri = options.uri;
    if (!isAuthenticatedPath(uri.path)) {
      handler.next(options);
      return;
    }
    if (!uri.hasScheme || uri.origin != _origin) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: ApiFailure.fromCode(ApiErrorCode.clientError),
        ),
      );
      return;
    }
    final token = await _tokenStore.readAccessToken();
    if (token == null || token.isEmpty) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: ApiFailure.fromCode(ApiErrorCode.unauthorized),
        ),
      );
      return;
    }
    options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }
}

/// Mengganti setiap error dengan [ApiFailure] teredaksi dan membuang body
/// respons mentah serta header Authorization agar tidak bocor ke log atau UI.
class ErrorRedactionInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final failure = ApiFailure.fromDioException(err);
    handler.next(
      DioException(
        requestOptions: err.requestOptions.copyWith(
          headers: Map.of(err.requestOptions.headers)..remove('Authorization'),
          data: null,
        ),
        type: err.type,
        error: failure,
      ),
    );
  }
}
