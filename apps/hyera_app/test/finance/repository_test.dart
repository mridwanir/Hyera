// app-v0.4.0 F1: klien 4 endpoint Finance lewat adapter palsu.
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/api/dio_client.dart';
import 'package:hyera_app/core/api/token_store.dart';
import 'package:hyera_app/core/config/app_config.dart';
import 'package:hyera_app/features/finance/data/finance_repository.dart';
import 'package:hyera_app/features/finance/domain/finance_models.dart';

import '../helpers/fake_server_adapter.dart';

({HttpFinanceRepository repo, FakeServerAdapter server}) _setup(
  Map<String, Object Function(RequestOptions)> routes,
) {
  final server = FakeServerAdapter(routes);
  final tokens = InMemoryTokenStore()..writeAccessToken('hyr_tokenUjiSintetis');
  final dio = buildHyeraDio(
    const AppConfig(apiBaseUrl: 'https://gw.example.test'),
    tokenStore: tokens,
    adapter: server,
  );
  return (repo: HttpFinanceRepository(dio), server: server);
}

Object Function(RequestOptions) _ok(String name) =>
    (_) => FakeReply(200, fixture(name));

Object Function(RequestOptions) _err(int status, String name) =>
    (_) => FakeReply(status, fixture(name));

Object Function(RequestOptions) _raw(int status, String body) =>
    (_) => FakeReply(status, body);

TypeMatcher<ApiFailure> _failure(String code) =>
    isA<ApiFailure>().having((f) => f.code, 'code', code);

void main() {
  test(
    'summary: query period, Bearer terpasang, tanpa no-cache bawaan',
    () async {
      final s = _setup({
        'GET /api/v1/finance/summary': _ok('v1_finance_summary_ok.json'),
      });
      final env = await s.repo.summary(FinancePeriod.lastMonth);
      expect(env.payload!.transactionCount, 12);
      final req = s.server.requests.single;
      expect(req.queryParameters, {'period': 'last_month'});
      expect(req.headers['Authorization'], 'Bearer hyr_tokenUjiSintetis');
      expect(req.headers.containsKey('Cache-Control'), isFalse);
    },
  );

  test('noCache mengirim Cache-Control: no-cache', () async {
    final s = _setup({
      'GET /api/v1/finance/portfolio': _ok('v1_finance_portfolio_partial.json'),
    });
    await s.repo.portfolio(noCache: true);
    expect(s.server.requests.single.headers['Cache-Control'], 'no-cache');
  });

  test('transactions: limit 30, kursor diteruskan apa adanya', () async {
    final s = _setup({
      'GET /api/v1/finance/transactions': _ok(
        'v1_finance_transactions_page.json',
      ),
    });
    final env = await s.repo.transactions(
      FinancePeriod.thisMonth,
      cursor: 'eyJ2IjoxfQ',
    );
    expect(env.payload!.nextCursor, 'eyJ2IjoxfQ');
    expect(s.server.requests.single.queryParameters, {
      'period': 'this_month',
      'limit': 30,
      'cursor': 'eyJ2IjoxfQ',
    });
  });

  test('transactions halaman pertama tanpa parameter cursor', () async {
    final s = _setup({
      'GET /api/v1/finance/transactions': _ok(
        'v1_finance_transactions_empty.json',
      ),
    });
    final env = await s.repo.transactions(FinancePeriod.thisMonth);
    expect(env.status, ReadStatus.empty);
    expect(
      s.server.requests.single.queryParameters.containsKey('cursor'),
      isFalse,
    );
  });

  test('transaction: ref di-encode di path', () async {
    final s = _setup({
      'GET /api/v1/finance/transactions/tx%2F1': _ok(
        'v1_finance_transaction_ok.json',
      ),
    });
    final env = await s.repo.transaction('tx/1');
    expect(env.payload!.amount.amount, '45000');
  });

  group('error server dipetakan dari code di body', () {
    test('409 stale_cursor', () async {
      final s = _setup({
        'GET /api/v1/finance/transactions': _err(
          409,
          'v1_finance_error_409_stale_cursor.json',
        ),
      });
      await expectLater(
        s.repo.transactions(FinancePeriod.thisMonth, cursor: 'x'),
        throwsA(_failure(ApiErrorCode.staleCursor)),
      );
    });

    test('503 feature_disabled', () async {
      final s = _setup({
        'GET /api/v1/finance/summary': _err(
          503,
          'v1_finance_error_503_feature_disabled.json',
        ),
      });
      await expectLater(
        s.repo.summary(FinancePeriod.thisMonth),
        throwsA(_failure(ApiErrorCode.featureDisabled)),
      );
    });

    test('503 read_unavailable bisa dicoba lagi', () async {
      final s = _setup({
        'GET /api/v1/finance/portfolio': _err(
          503,
          'v1_finance_error_503_read_unavailable.json',
        ),
      });
      await expectLater(
        s.repo.portfolio(),
        throwsA(
          _failure(
            ApiErrorCode.readUnavailable,
          ).having((f) => f.retryable, 'retryable', isTrue),
        ),
      );
    });

    test('504 read_timeout', () async {
      final s = _setup({
        'GET /api/v1/finance/summary': _raw(
          504,
          '{"code":"read_timeout","safe_message":"Pembacaan data terlalu lama. Coba lagi.","correlation_id":"corr-1","retryable":true}',
        ),
      });
      await expectLater(
        s.repo.summary(FinancePeriod.thisMonth),
        throwsA(_failure(ApiErrorCode.readTimeout)),
      );
    });

    test('429 rate_limited membawa Retry-After', () async {
      final s = _setup({
        'GET /api/v1/finance/summary': (_) => FakeReply(
          429,
          fixture('v1_error_429_rate_limited.json'),
          headers: {'retry-after': '12'},
        ),
      });
      await expectLater(
        s.repo.summary(FinancePeriod.thisMonth),
        throwsA(
          _failure(ApiErrorCode.rateLimited).having(
            (f) => f.retryAfter,
            'retryAfter',
            const Duration(seconds: 12),
          ),
        ),
      );
    });

    test('404 not_found pada detail', () async {
      final s = _setup({
        'GET /api/v1/finance/transactions/x': _raw(
          404,
          '{"code":"not_found","safe_message":"Data tidak ditemukan.","correlation_id":"c","retryable":false}',
        ),
      });
      await expectLater(
        s.repo.transaction('x'),
        throwsA(_failure(ApiErrorCode.notFound)),
      );
    });
  });

  group('respons rusak', () {
    test('JSON rusak → invalid_response', () async {
      final s = _setup({'GET /api/v1/finance/summary': _raw(200, '{rusak')});
      await expectLater(
        s.repo.summary(FinancePeriod.thisMonth),
        throwsA(_failure(ApiErrorCode.invalidResponse)),
      );
    });

    test('schema major 2 → versi tidak cocok (bukan crash)', () async {
      final body = fixture(
        'v1_finance_summary_ok.json',
      ).replaceFirst('finance.summary/1', 'finance.summary/2');
      final s = _setup({'GET /api/v1/finance/summary': _raw(200, body)});
      await expectLater(
        s.repo.summary(FinancePeriod.thisMonth),
        throwsA(_failure(ApiErrorCode.unsupportedContractVersion)),
      );
    });

    test('amplop status=error di dalam 200 menjadi kegagalan', () async {
      const body =
          '{"api_contract_version":"v1","schema_version":"finance.summary/1",'
          '"generated_at":"2026-12-19T10:00:00Z","source_as_of":{},'
          '"freshness":"unknown","status":"error","partial_reasons":[],'
          '"safe_error":{"code":"read_unavailable","message":"Data keuangan belum bisa dibaca."},'
          '"revision":"","payload":null}';
      final s = _setup({'GET /api/v1/finance/summary': _raw(200, body)});
      await expectLater(
        s.repo.summary(FinancePeriod.thisMonth),
        throwsA(_failure(ApiErrorCode.readUnavailable)),
      );
    });

    test('jaringan putus → network_unavailable', () async {
      final s = _setup({
        'GET /api/v1/finance/summary': (_) => DioExceptionType.connectionError,
      });
      await expectLater(
        s.repo.summary(FinancePeriod.thisMonth),
        throwsA(_failure(ApiErrorCode.networkUnavailable)),
      );
    });
  });

  group('sesi', () {
    test('401 memanggil onUnauthorized (alur logout yang ada)', () async {
      var unauthorized = 0;
      final s = _setup({
        'GET /api/v1/finance/summary': _err(401, 'error_unauthorized.json'),
      });
      final repo = SessionAwareFinanceRepository(
        s.repo,
        onUnauthorized: () async => unauthorized++,
      );
      await expectLater(
        repo.summary(FinancePeriod.thisMonth),
        throwsA(_failure(ApiErrorCode.unauthorized)),
      );
      expect(unauthorized, 1);
    });

    test('503/504/429 bukan logout', () async {
      var unauthorized = 0;
      for (final (status, name) in [
        (503, 'v1_finance_error_503_read_unavailable.json'),
        (503, 'v1_finance_error_503_feature_disabled.json'),
        (429, 'v1_error_429_rate_limited.json'),
      ]) {
        final s = _setup({'GET /api/v1/finance/summary': _err(status, name)});
        final repo = SessionAwareFinanceRepository(
          s.repo,
          onUnauthorized: () async => unauthorized++,
        );
        await expectLater(
          repo.summary(FinancePeriod.thisMonth),
          throwsA(isA<ApiFailure>()),
        );
      }
      expect(unauthorized, 0);
    });

    test('build tanpa server: feature_disabled', () async {
      await expectLater(
        const DisabledFinanceRepository().portfolio(),
        throwsA(_failure(ApiErrorCode.featureDisabled)),
      );
    });
  });
}
