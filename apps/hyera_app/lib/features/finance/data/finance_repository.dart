import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/json_reader.dart';
import '../domain/finance_models.dart';

/// Pintu baca-saja ke `/api/v1/finance/*`. Jawaban hanya hidup di memori;
/// tidak ada penulisan ke disk. [noCache] dipakai khusus tarik-untuk-muat-ulang.
abstract interface class FinanceRepository {
  Future<ReadEnvelope<SummaryPayload>> summary(
    FinancePeriod period, {
    bool noCache = false,
  });

  Future<ReadEnvelope<TransactionsPayload>> transactions(
    FinancePeriod period, {
    String? cursor,
    int limit = 30,
    bool noCache = false,
  });

  Future<ReadEnvelope<FinanceTransaction>> transaction(String ref);

  Future<ReadEnvelope<PortfolioPayload>> portfolio({bool noCache = false});
}

class HttpFinanceRepository implements FinanceRepository {
  HttpFinanceRepository(this._dio);

  final Dio _dio;

  static const _base = '/api/v1/finance';

  @override
  Future<ReadEnvelope<SummaryPayload>> summary(
    FinancePeriod period, {
    bool noCache = false,
  }) => _get(
    '$_base/summary',
    query: {'period': period.wire},
    noCache: noCache,
    schemaPrefix: 'finance.summary',
    parse: SummaryPayload.fromReader,
  );

  @override
  Future<ReadEnvelope<TransactionsPayload>> transactions(
    FinancePeriod period, {
    String? cursor,
    int limit = 30,
    bool noCache = false,
  }) => _get(
    '$_base/transactions',
    query: {'period': period.wire, 'limit': limit, 'cursor': ?cursor},
    noCache: noCache,
    schemaPrefix: 'finance.transactions',
    parse: TransactionsPayload.fromReader,
  );

  @override
  Future<ReadEnvelope<FinanceTransaction>> transaction(String ref) => _get(
    '$_base/transactions/${Uri.encodeComponent(ref)}',
    schemaPrefix: 'finance.transaction',
    parse: FinanceTransaction.fromReader,
  );

  @override
  Future<ReadEnvelope<PortfolioPayload>> portfolio({bool noCache = false}) =>
      _get(
        '$_base/portfolio',
        noCache: noCache,
        schemaPrefix: 'finance.portfolio',
        parse: PortfolioPayload.fromReader,
      );

  Future<ReadEnvelope<T>> _get<T>(
    String path, {
    Map<String, Object?>? query,
    bool noCache = false,
    required String schemaPrefix,
    required T Function(JsonReader) parse,
  }) async {
    final Response<String> response;
    try {
      response = await _dio.get<String>(
        path,
        queryParameters: query,
        options: noCache
            ? Options(headers: {'Cache-Control': 'no-cache'})
            : null,
      );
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
    final ReadEnvelope<T> envelope;
    try {
      envelope = ReadEnvelope.parse<T>(
        decoded,
        schemaPrefix: schemaPrefix,
        payloadParser: parse,
      );
    } on ApiFailure catch (f) {
      throw ApiFailure(
        code: f.code,
        safeMessage: f.safeMessage,
        correlationId: correlationId,
      );
    }
    if (envelope.status == ReadStatus.error) {
      // Core melaporkan galat di dalam amplop 200: jadikan kegagalan biasa.
      final code = envelope.safeError?.code;
      throw ApiFailure.fromCode(
        code == ApiErrorCode.notFound
            ? ApiErrorCode.notFound
            : ApiErrorCode.readUnavailable,
        correlationId: correlationId,
        retryable: code != ApiErrorCode.notFound,
      );
    }
    return envelope;
  }
}

/// Dipakai saat build tanpa server (mock): fitur Finance tidak tersedia.
class DisabledFinanceRepository implements FinanceRepository {
  const DisabledFinanceRepository();

  static ApiFailure get _off =>
      ApiFailure.fromCode(ApiErrorCode.featureDisabled, httpStatus: 503);

  @override
  Future<ReadEnvelope<SummaryPayload>> summary(
    FinancePeriod period, {
    bool noCache = false,
  }) => Future.error(_off);

  @override
  Future<ReadEnvelope<TransactionsPayload>> transactions(
    FinancePeriod period, {
    String? cursor,
    int limit = 30,
    bool noCache = false,
  }) => Future.error(_off);

  @override
  Future<ReadEnvelope<FinanceTransaction>> transaction(String ref) =>
      Future.error(_off);

  @override
  Future<ReadEnvelope<PortfolioPayload>> portfolio({bool noCache = false}) =>
      Future.error(_off);
}

/// `401` mengakhiri sesi lokal (pola sama dengan `SessionAwareRepository`).
/// `503`/`504` tidak: itu keadaan error per bagian.
class SessionAwareFinanceRepository implements FinanceRepository {
  SessionAwareFinanceRepository(this._inner, {required this.onUnauthorized});

  final FinanceRepository _inner;
  final Future<void> Function() onUnauthorized;

  @override
  Future<ReadEnvelope<SummaryPayload>> summary(
    FinancePeriod period, {
    bool noCache = false,
  }) => _guard(() => _inner.summary(period, noCache: noCache));

  @override
  Future<ReadEnvelope<TransactionsPayload>> transactions(
    FinancePeriod period, {
    String? cursor,
    int limit = 30,
    bool noCache = false,
  }) => _guard(
    () => _inner.transactions(
      period,
      cursor: cursor,
      limit: limit,
      noCache: noCache,
    ),
  );

  @override
  Future<ReadEnvelope<FinanceTransaction>> transaction(String ref) =>
      _guard(() => _inner.transaction(ref));

  @override
  Future<ReadEnvelope<PortfolioPayload>> portfolio({bool noCache = false}) =>
      _guard(() => _inner.portfolio(noCache: noCache));

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiFailure catch (f) {
      if (f.code == ApiErrorCode.unauthorized) await onUnauthorized();
      rethrow;
    }
  }
}

/// Cache memori bersama (app-v0.4.1, desain §7): `summary(period)` dan
/// `portfolio` dipakai bersama Home dan S08. Hanya memori, tanpa disk.
///
/// - TTL dihitung dari waktu ambil asli ([ttl]), tidak diperpanjang saat dibaca.
/// - Single-flight per kunci: panggilan serentak menunggu Future yang sama.
/// - `noCache: true` melewati cache lalu menggantikan entri.
/// - [dispose] (ganti sesi, logout, `401`) membuang entri dan membuat respons
///   yang datang kemudian tidak ditulis ke cache.
/// - `transactions`/`transaction` tidak di-cache.
class CachingFinanceRepository implements FinanceRepository {
  CachingFinanceRepository(
    this._inner, {
    this.ttl = const Duration(minutes: 5),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final FinanceRepository _inner;
  final Duration ttl;
  final DateTime Function() _now;

  final _entries = <String, _CacheEntry>{};
  final _inFlight = <String, Future<Object?>>{};
  int _epoch = 0;

  /// Membuang semua entri dan menandai respons yang sedang jalan sebagai basi.
  void dispose() {
    _epoch++;
    _entries.clear();
    _inFlight.clear();
  }

  @override
  Future<ReadEnvelope<SummaryPayload>> summary(
    FinancePeriod period, {
    bool noCache = false,
  }) => _cached(
    'summary:${period.wire}',
    noCache,
    (nc) => _inner.summary(period, noCache: nc),
  );

  @override
  Future<ReadEnvelope<PortfolioPayload>> portfolio({bool noCache = false}) =>
      _cached('portfolio', noCache, (nc) => _inner.portfolio(noCache: nc));

  @override
  Future<ReadEnvelope<TransactionsPayload>> transactions(
    FinancePeriod period, {
    String? cursor,
    int limit = 30,
    bool noCache = false,
  }) => _inner.transactions(
    period,
    cursor: cursor,
    limit: limit,
    noCache: noCache,
  );

  @override
  Future<ReadEnvelope<FinanceTransaction>> transaction(String ref) =>
      _inner.transaction(ref);

  Future<ReadEnvelope<T>> _cached<T>(
    String key,
    bool noCache,
    Future<ReadEnvelope<T>> Function(bool noCache) fetch,
  ) {
    if (!noCache) {
      final hit = _entries[key];
      if (hit != null && _now().difference(hit.fetchedAt) < ttl) {
        return Future.value(hit.envelope as ReadEnvelope<T>);
      }
      final running = _inFlight[key];
      if (running != null) return running as Future<ReadEnvelope<T>>;
    }
    final epoch = _epoch;
    final future = fetch(noCache).then((env) {
      if (epoch != _epoch) throw ApiFailure.fromCode(ApiErrorCode.unknown);
      _entries[key] = _CacheEntry(env, _now());
      return env;
    });
    late final Future<ReadEnvelope<T>> tracked;
    tracked = future.whenComplete(() {
      if (epoch == _epoch && identical(_inFlight[key], tracked)) {
        _inFlight.remove(key);
      }
    });
    _inFlight[key] = tracked;
    return tracked;
  }
}

class _CacheEntry {
  const _CacheEntry(this.envelope, this.fetchedAt);

  final Object envelope;
  final DateTime fetchedAt;
}
