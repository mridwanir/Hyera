// app-v0.4.0 F1/F2: pengendali baca, muat ulang, dan paging transaksi.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/session/session_controller.dart';
import 'package:hyera_app/features/finance/application/finance_controllers.dart';
import 'package:hyera_app/features/finance/domain/finance_models.dart';

import '../helpers/test_overrides.dart';
import 'fake_finance_repository.dart';

Future<ProviderContainer> _container(
  WidgetTester tester,
  FakeFinanceRepository repo,
) async {
  final backend = TestBackend();
  await tester.runAsync(backend.signIn);
  final c = ProviderContainer(
    overrides: [
      ...backend.overrides,
      financeRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(c.dispose);
  c.listen(sessionProvider, (_, _) {});
  await tester.pump();
  await tester.pump();
  return c;
}

Map<String, Object?> _page(
  String generatedAt,
  List<String> refs,
  String? next,
) {
  final j = jsonFixture('v1_finance_transactions_page.json');
  final payload = Map<String, Object?>.of(
    j['payload']! as Map<String, Object?>,
  );
  final template =
      (payload['items']! as List<Object?>).first! as Map<String, Object?>;
  payload['items'] = [
    for (final r in refs) {...template, 'ref': r},
  ];
  payload['next_cursor'] = next;
  return {...j, 'generated_at': generatedAt, 'payload': payload};
}

ApiFailure _fail(String code) => ApiFailure.fromCode(code);

void main() {
  testWidgets('summary: muat awal otomatis, data tersimpan', (tester) async {
    final repo = FakeFinanceRepository(
      onSummary: (_, _) async => summaryEnvelope(),
    );
    final c = await _container(tester, repo);
    final sub = c.listen(
      financeSummaryProvider(FinancePeriod.thisMonth),
      (_, _) {},
    );
    expect(sub.read().loading, isTrue);
    await tester.pump();
    await tester.pump();
    final s = sub.read();
    expect(s.loading, isFalse);
    expect(s.data!.payload!.transactionCount, 12);
    expect(repo.calls, ['summary:this_month:c']);
  });

  testWidgets('summary gagal: error tanpa data, coba lagi memuat', (
    tester,
  ) async {
    var n = 0;
    final repo = FakeFinanceRepository(
      onSummary: (_, _) async {
        if (n++ == 0) throw _fail(ApiErrorCode.readUnavailable);
        return summaryEnvelope();
      },
    );
    final c = await _container(tester, repo);
    final p = financeSummaryProvider(FinancePeriod.thisMonth);
    final sub = c.listen(p, (_, _) {});
    await tester.pump();
    await tester.pump();
    expect(sub.read().data, isNull);
    expect(sub.read().error!.code, ApiErrorCode.readUnavailable);
    await c.read(p.notifier).load();
    expect(sub.read().error, isNull);
    expect(sub.read().data, isNotNull);
  });

  testWidgets('muat ulang: konten dipertahankan, hasil dibedakan', (
    tester,
  ) async {
    var gen = '2026-12-19T10:00:00Z';
    final repo = FakeFinanceRepository(
      onSummary: (_, nc) async => summaryEnvelope({
        ...jsonFixture('v1_finance_summary_ok.json'),
        'generated_at': gen,
      }),
    );
    final c = await _container(tester, repo);
    final p = financeSummaryProvider(FinancePeriod.thisMonth);
    final sub = c.listen(p, (_, _) {});
    await tester.pump();
    await tester.pump();
    // generated_at sama → cache server terkonfirmasi.
    expect(await c.read(p.notifier).refresh(), RefreshOutcome.cached);
    gen = '2026-12-19T10:07:00Z';
    expect(await c.read(p.notifier).refresh(), RefreshOutcome.updated);
    expect(repo.calls.where((e) => e.endsWith(':nc')), hasLength(2));
    expect(sub.read().data!.generatedAt, DateTime.utc(2026, 12, 19, 10, 7));
  });

  testWidgets('muat ulang gagal: konten lama tetap, rate limit dibedakan', (
    tester,
  ) async {
    var fail = false;
    var code = ApiErrorCode.rateLimited;
    final repo = FakeFinanceRepository(
      onSummary: (_, _) async {
        if (fail) throw _fail(code);
        return summaryEnvelope();
      },
    );
    final c = await _container(tester, repo);
    final p = financeSummaryProvider(FinancePeriod.thisMonth);
    final sub = c.listen(p, (_, _) {});
    await tester.pump();
    await tester.pump();
    fail = true;
    expect(await c.read(p.notifier).refresh(), RefreshOutcome.rateLimited);
    expect(sub.read().data, isNotNull);
    expect(sub.read().error!.code, ApiErrorCode.rateLimited);
    code = ApiErrorCode.readTimeout;
    expect(await c.read(p.notifier).refresh(), RefreshOutcome.failed);
    expect(sub.read().data!.revision, 'rev-summary-0001');
  });

  testWidgets('belum login: tidak ada panggilan jaringan', (tester) async {
    final backend = TestBackend(); // tanpa signIn
    final repo = FakeFinanceRepository(
      onSummary: (_, _) async => summaryEnvelope(),
      onPortfolio: (_) async => portfolioEnvelope(),
    );
    final c = ProviderContainer(
      overrides: [
        ...backend.overrides,
        financeRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(c.dispose);
    c.listen(sessionProvider, (_, _) {});
    await tester.pump();
    await tester.pump();
    expect(c.read(sessionProvider).status, SessionStatus.signedOut);
    c.listen(financeSummaryProvider(FinancePeriod.thisMonth), (_, _) {});
    c.listen(financePortfolioProvider, (_, _) {});
    await tester.pump();
    expect(repo.calls, isEmpty);
  });

  group('transaksi berhalaman', () {
    testWidgets('halaman 2 ditambahkan; akhir bila tanpa kursor', (
      tester,
    ) async {
      final repo = FakeFinanceRepository(
        onTransactions: (_, cursor, _) async => cursor == null
            ? transactionsEnvelope(
                _page('2026-12-19T10:00:00Z', ['a', 'b'], 'k1'),
              )
            : transactionsEnvelope(_page('2026-12-19T10:00:00Z', ['c'], null)),
      );
      final c = await _container(tester, repo);
      final p = financeTransactionsProvider(FinancePeriod.thisMonth);
      final sub = c.listen(p, (_, _) {});
      await tester.pump();
      await tester.pump();
      expect(sub.read().items.map((e) => e.ref), ['a', 'b']);
      expect(sub.read().ended, isFalse);
      await c.read(p.notifier).loadMore();
      expect(sub.read().items.map((e) => e.ref), ['a', 'b', 'c']);
      expect(sub.read().ended, isTrue);
      await c.read(p.notifier).loadMore(); // sudah habis: tanpa panggilan
      expect(repo.calls, ['tx:this_month:-:c', 'tx:this_month:k1:c']);
    });

    testWidgets(
      '409 stale_cursor: muat ulang dari awal, tanpa campur, sekali',
      (tester) async {
        var round = 0;
        final repo = FakeFinanceRepository(
          onTransactions: (_, cursor, _) async {
            if (cursor != null) throw _fail(ApiErrorCode.staleCursor);
            round++;
            return transactionsEnvelope(
              round == 1
                  ? _page('2026-12-19T10:00:00Z', ['lama1', 'lama2'], 'k1')
                  : _page('2026-12-19T10:09:00Z', ['baru1', 'baru2'], 'k9'),
            );
          },
        );
        final c = await _container(tester, repo);
        final p = financeTransactionsProvider(FinancePeriod.thisMonth);
        final sub = c.listen(p, (_, _) {});
        await tester.pump();
        await tester.pump();
        await c.read(p.notifier).loadMore();
        final s = sub.read();
        expect(s.items.map((e) => e.ref), ['baru1', 'baru2']);
        expect(s.staleNotice, isTrue);
        expect(s.reloadingStale, isFalse);
        expect(s.nextCursor, 'k9');
        // Tepat satu muat ulang: halaman awal, halaman 2 (409), halaman awal.
        expect(repo.calls.length, 3);
        c.read(p.notifier).dismissStaleNotice();
        expect(sub.read().staleNotice, isNull);
      },
    );

    testWidgets(
      'muat ulang setelah stale gagal: pemberitahuan gagal, tanpa loop',
      (tester) async {
        var round = 0;
        final repo = FakeFinanceRepository(
          onTransactions: (_, cursor, _) async {
            round++;
            if (round == 1) {
              return transactionsEnvelope(
                _page('2026-12-19T10:00:00Z', ['a'], 'k1'),
              );
            }
            if (cursor != null) throw _fail(ApiErrorCode.staleCursor);
            throw _fail(ApiErrorCode.readUnavailable);
          },
        );
        final c = await _container(tester, repo);
        final p = financeTransactionsProvider(FinancePeriod.thisMonth);
        final sub = c.listen(p, (_, _) {});
        await tester.pump();
        await tester.pump();
        await c.read(p.notifier).loadMore();
        expect(sub.read().staleNotice, isFalse);
        expect(repo.calls.length, 3);
      },
    );

    testWidgets(
      'halaman gagal dimuat: moreFailed, daftar tetap, bisa diulang',
      (tester) async {
        var fail = true;
        final repo = FakeFinanceRepository(
          onTransactions: (_, cursor, _) async {
            if (cursor == null) {
              return transactionsEnvelope(
                _page('2026-12-19T10:00:00Z', ['a'], 'k1'),
              );
            }
            if (fail) throw _fail(ApiErrorCode.readUnavailable);
            return transactionsEnvelope(
              _page('2026-12-19T10:00:00Z', ['b'], null),
            );
          },
        );
        final c = await _container(tester, repo);
        final p = financeTransactionsProvider(FinancePeriod.thisMonth);
        final sub = c.listen(p, (_, _) {});
        await tester.pump();
        await tester.pump();
        await c.read(p.notifier).loadMore();
        expect(sub.read().moreFailed, isTrue);
        expect(sub.read().items.map((e) => e.ref), ['a']);
        fail = false;
        await c.read(p.notifier).loadMore();
        expect(sub.read().moreFailed, isFalse);
        expect(sub.read().items.map((e) => e.ref), ['a', 'b']);
      },
    );

    testWidgets('muat ulang halaman pertama mempertahankan daftar bila gagal', (
      tester,
    ) async {
      var fail = false;
      final repo = FakeFinanceRepository(
        onTransactions: (_, cursor, _) async {
          if (fail) throw _fail(ApiErrorCode.readUnavailable);
          return transactionsEnvelope(
            _page('2026-12-19T10:00:00Z', ['a'], null),
          );
        },
      );
      final c = await _container(tester, repo);
      final p = financeTransactionsProvider(FinancePeriod.thisMonth);
      final sub = c.listen(p, (_, _) {});
      await tester.pump();
      await tester.pump();
      fail = true;
      expect(await c.read(p.notifier).refresh(), RefreshOutcome.failed);
      expect(sub.read().items.map((e) => e.ref), ['a']);
      expect(sub.read().error, isNotNull);
    });
  });

  testWidgets('portofolio: partial dimuat apa adanya', (tester) async {
    final repo = FakeFinanceRepository(
      onPortfolio: (_) async => portfolioEnvelope(),
    );
    final c = await _container(tester, repo);
    final sub = c.listen(financePortfolioProvider, (_, _) {});
    await tester.pump();
    await tester.pump();
    expect(sub.read().data!.isPartial, isTrue);
    expect(sub.read().data!.payload!.coverage.valued, 2);
  });
}
