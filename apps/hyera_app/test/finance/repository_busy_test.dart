// app-v0.4.1 F-APP-32: batas 2 baca Finance bersamaan + ulang satu kali untuk
// 503 busy (read_unavailable dengan Retry-After).
import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/api/dio_client.dart';
import 'package:hyera_app/core/api/token_store.dart';
import 'package:hyera_app/core/config/app_config.dart';
import 'package:hyera_app/features/finance/data/finance_repository.dart';
import 'package:hyera_app/features/finance/domain/finance_models.dart';

import '../helpers/fake_server_adapter.dart';

/// Adapter yang menahan jawaban dan mencatat jumlah request bersamaan.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);

  final FutureOr<ResponseBody> Function(RequestOptions, int attempt) reply;
  final started = <String>[];
  final _attempts = <String, int>{};
  int active = 0;
  int maxActive = 0;
  Completer<void>? gate;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final key = options.path;
    final attempt = _attempts.update(key, (n) => n + 1, ifAbsent: () => 1);
    started.add('$key#$attempt');
    active++;
    if (active > maxActive) maxActive = active;
    try {
      await gate?.future;
      return await reply(options, attempt);
    } finally {
      active--;
    }
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, String body, {Map<String, String>? headers}) =>
    ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        for (final e in (headers ?? const <String, String>{}).entries)
          e.key: [e.value],
      },
    );

ResponseBody _ok(RequestOptions o) {
  final name = switch (o.path) {
    '/api/v1/finance/summary' => 'v1_finance_summary_ok.json',
    '/api/v1/finance/transactions' => 'v1_finance_transactions_page.json',
    _ => 'v1_finance_portfolio_partial.json',
  };
  return _json(200, fixture(name));
}

ResponseBody _busy() => _json(
  503,
  '{"code":"read_unavailable","safe_message":"Data keuangan belum dapat dimuat.",'
  '"correlation_id":"corr-busy","retryable":true}',
  headers: {'retry-after': '1'},
);

({HttpFinanceRepository repo, _Adapter adapter, List<Duration> waits}) _setup(
  FutureOr<ResponseBody> Function(RequestOptions, int) reply,
) {
  final adapter = _Adapter(reply);
  final waits = <Duration>[];
  final dio = buildHyeraDio(
    const AppConfig(apiBaseUrl: 'https://gw.example.test'),
    tokenStore: InMemoryTokenStore()..writeAccessToken('hyr_tokenUjiSintetis'),
    adapter: adapter,
  );
  final repo = HttpFinanceRepository(dio, delay: (d) async => waits.add(d));
  return (repo: repo, adapter: adapter, waits: waits);
}

TypeMatcher<ApiFailure> _failure(String code) =>
    isA<ApiFailure>().having((f) => f.code, 'code', code);

void main() {
  test('3 baca paralel: paling banyak 2 bersamaan, semuanya selesai', () async {
    final s = _setup((o, _) => _ok(o));
    s.adapter.gate = Completer<void>();
    final all = Future.wait<Object>([
      s.repo.summary(FinancePeriod.thisMonth),
      s.repo.transactions(FinancePeriod.thisMonth),
      s.repo.portfolio(),
    ]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(s.adapter.started, hasLength(2)); // yang ketiga menunggu
    expect(s.adapter.active, 2);
    s.adapter.gate!.complete();
    final results = await all;
    expect(results, hasLength(3));
    expect(s.adapter.maxActive, 2);
    expect(s.adapter.started, hasLength(3));
    expect(s.waits, isEmpty);
  });

  test('batas berlaku untuk semua op, termasuk detail transaksi', () async {
    final s = _setup(
      (o, _) => o.path.contains('/transactions/')
          ? _json(200, fixture('v1_finance_transaction_ok.json'))
          : _ok(o),
    );
    s.adapter.gate = Completer<void>();
    final all = Future.wait<Object>([
      s.repo.summary(FinancePeriod.thisMonth),
      s.repo.portfolio(),
      s.repo.transactions(FinancePeriod.lastMonth),
      s.repo.transaction('DEMO-1'),
      s.repo.summary(FinancePeriod.lastMonth),
    ]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    s.adapter.gate!.complete();
    await all;
    expect(s.adapter.maxActive, 2);
    expect(s.adapter.started, hasLength(5));
  });

  test('kegagalan satu baca melepas slot untuk yang menunggu', () async {
    final s = _setup(
      (o, _) => o.path.endsWith('/summary')
          ? _json(404, '{"code":"not_found","safe_message":"x"}')
          : _ok(o),
    );
    final results = await Future.wait<Object?>([
      s.repo
          .summary(FinancePeriod.thisMonth)
          .then<Object?>((v) => v, onError: (Object e) => e),
      s.repo.portfolio(),
      s.repo.transactions(FinancePeriod.thisMonth),
    ]);
    expect(results[0], isA<ApiFailure>());
    expect(results[1], isA<ReadEnvelope<PortfolioPayload>>());
    expect(results[2], isA<ReadEnvelope<TransactionsPayload>>());
  });

  test('busy sekali → satu ulangan setelah Retry-After, lalu sukses', () async {
    final s = _setup((o, attempt) => attempt == 1 ? _busy() : _ok(o));
    final env = await s.repo.summary(FinancePeriod.thisMonth);
    expect(env.payload, isNotNull);
    expect(s.adapter.started, [
      '/api/v1/finance/summary#1',
      '/api/v1/finance/summary#2',
    ]);
    expect(s.waits, [const Duration(seconds: 1)]);
  });

  test(
    'busy dua kali → gagal (read_unavailable), tepat dua percobaan',
    () async {
      final s = _setup((_, _) => _busy());
      await expectLater(
        s.repo.portfolio(),
        throwsA(_failure(ApiErrorCode.readUnavailable)),
      );
      expect(s.adapter.started, hasLength(2));
      expect(s.waits, hasLength(1));
    },
  );

  test('Retry-After besar dibatasi 3 dtk; tanpa nilai memakai 1 dtk', () async {
    final big = _setup(
      (o, attempt) => attempt == 1
          ? _json(
              503,
              '{"code":"read_unavailable","safe_message":"x"}',
              headers: {'retry-after': '30'},
            )
          : _ok(o),
    );
    await big.repo.summary(FinancePeriod.thisMonth);
    expect(big.waits, [const Duration(seconds: 3)]);
  });

  test('read_unavailable tanpa Retry-After tidak diulang', () async {
    final s = _setup(
      (_, _) => _json(
        503,
        '{"code":"read_unavailable","safe_message":"x","retryable":true}',
      ),
    );
    await expectLater(
      s.repo.summary(FinancePeriod.thisMonth),
      throwsA(_failure(ApiErrorCode.readUnavailable)),
    );
    expect(s.adapter.started, hasLength(1));
    expect(s.waits, isEmpty);
  });

  test('feature_disabled (503) dan read_timeout (504) tidak diulang', () async {
    for (final (status, code) in [
      (503, 'feature_disabled'),
      (504, 'read_timeout'),
    ]) {
      final s = _setup(
        (_, _) => _json(
          status,
          '{"code":"$code","safe_message":"x"}',
          headers: {'retry-after': '1'},
        ),
      );
      await expectLater(
        s.repo.portfolio(),
        throwsA(_failure(code)),
        reason: code,
      );
      expect(s.adapter.started, hasLength(1), reason: code);
      expect(s.waits, isEmpty, reason: code);
    }
  });
}
