// app-v0.4.1 Fase 1: K2 (muat saat ditampilkan) + K3 (mata Home per layar).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/app/router.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/session/session_controller.dart';
import 'package:hyera_app/features/finance/application/finance_controllers.dart';
import 'package:hyera_app/features/finance/application/finance_privacy.dart';
import 'package:hyera_app/features/finance/data/finance_repository.dart';
import 'package:hyera_app/features/finance/domain/finance_models.dart';
import 'package:hyera_app/features/home/application/home_finance_controllers.dart';
import 'package:hyera_app/features/home/application/home_finance_privacy.dart';

import '../finance/fake_finance_repository.dart';
import '../finance/finance_harness.dart';
import '../helpers/test_overrides.dart';

class _Clock {
  DateTime now = DateTime.utc(2026, 12, 20, 10);
  DateTime call() => now;
}

Future<({ProviderContainer c, FakeFinanceRepository repo, _Clock clock})> _pump(
  WidgetTester tester, {
  FakeFinanceRepository? repo,
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = TestBackend(financeRead: true);
  await tester.runAsync(backend.signIn);
  final fake = repo ?? defaultRepo();
  final clock = _Clock();
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      ...backend.overrides,
      // Menimpa lapisan mentah supaya cache bersama ikut diuji.
      financeBackendRepositoryProvider.overrideWithValue(fake),
      financeCacheClockProvider.overrideWithValue(clock.call),
    ],
  );
  addTearDown(c.dispose);
  // Kartu Home akan menahan provider ini; di test ditahan manual (autoDispose).
  c
    ..listen(homeFinanceSummaryProvider, (_, _) {})
    ..listen(homeFinancePortfolioProvider, (_, _) {});
  await tester.pumpWidget(
    UncontrolledProviderScope(container: c, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  return (c: c, repo: fake, clock: clock);
}

Future<void> _revealHome(WidgetTester tester, ProviderContainer c) async {
  c.read(homeFinanceHiddenProvider.notifier).reveal();
  await Future.wait([
    c.read(homeFinanceSummaryProvider.notifier).reveal(),
    c.read(homeFinancePortfolioProvider.notifier).reveal(),
  ]);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('K2: Home tampil tanpa satu pun request Finance', (tester) async {
    final p = await _pump(tester);
    expect(p.c.read(routerProvider).state.uri.path, AppRoutes.home);
    // Membangun provider Home pun tidak memuat apa-apa.
    expect(p.c.read(homeFinanceSummaryProvider).data, isNull);
    expect(p.c.read(homeFinancePortfolioProvider).loading, isFalse);
    expect(p.c.read(homeFinanceHiddenProvider), isTrue);
    expect(p.repo.calls, isEmpty);
  });

  testWidgets('K2: ketuk mata memuat summary + portfolio paralel, mandiri', (
    tester,
  ) async {
    var failPortfolio = true;
    final repo = FakeFinanceRepository(
      onSummary: (_, _) async => summaryEnvelope(),
      onPortfolio: (_) async => failPortfolio
          ? throw ApiFailure.fromCode(ApiErrorCode.readUnavailable)
          : portfolioEnvelope(),
    );
    final p = await _pump(tester, repo: repo);
    await _revealHome(tester, p.c);
    expect(p.repo.calls, ['summary:this_month:c', 'pf:c']);
    expect(p.c.read(homeFinanceSummaryProvider).data, isNotNull);
    // Portofolio gagal tidak mengganggu selisih.
    expect(p.c.read(homeFinancePortfolioProvider).error, isNotNull);
    expect(p.c.read(homeFinancePortfolioProvider).data, isNull);
    failPortfolio = false;
    await p.c.read(homeFinancePortfolioProvider.notifier).reveal();
    expect(p.c.read(homeFinancePortfolioProvider).data, isNotNull);
    expect(p.c.read(homeFinancePortfolioProvider).error, isNull);
  });

  testWidgets('K2: Home → Finance tidak memicu request ganda (cache bersama)', (
    tester,
  ) async {
    final p = await _pump(tester);
    await _revealHome(tester, p.c);
    p.repo.calls.clear();
    p.c.read(routerProvider).go(AppRoutes.finance);
    await tester.pumpAndSettle();
    // Finance memuat transaksi sendiri; summary + portfolio dari cache.
    expect(p.repo.calls.where((c) => c.startsWith('summary')), isEmpty);
    expect(p.repo.calls.where((c) => c.startsWith('pf')), isEmpty);
    expect(p.repo.calls.where((c) => c.startsWith('tx:')), hasLength(1));
    // Tarik-muat-ulang S08 tetap melewati cache.
    p.repo.calls.clear();
    await p.c
        .read(financeSummaryProvider(FinancePeriod.thisMonth).notifier)
        .refresh();
    expect(p.repo.calls, ['summary:this_month:nc']);
  });

  testWidgets('K2: Finance dulu lalu Home memakai cache yang sama', (
    tester,
  ) async {
    final p = await _pump(tester);
    p.c.read(routerProvider).go(AppRoutes.finance);
    await tester.pumpAndSettle();
    p.repo.calls.clear();
    p.c.read(routerProvider).go(AppRoutes.home);
    await tester.pumpAndSettle();
    await _revealHome(tester, p.c);
    expect(p.repo.calls, isEmpty);
  });

  testWidgets('cache: TTL 5 menit dari waktu ambil asli, tidak diperpanjang', (
    tester,
  ) async {
    final p = await _pump(tester);
    await _revealHome(tester, p.c);
    p.clock.now = p.clock.now.add(const Duration(minutes: 4, seconds: 59));
    await p.c.read(homeFinanceSummaryProvider.notifier).reveal();
    expect(p.repo.calls.where((c) => c.startsWith('summary')), hasLength(1));
    // 5:01 sejak ambil asli (bukan sejak baca terakhir) → ambil ulang.
    p.clock.now = p.clock.now.add(const Duration(seconds: 2));
    await p.c.read(homeFinanceSummaryProvider.notifier).reveal();
    expect(p.repo.calls.where((c) => c.startsWith('summary')), hasLength(2));
  });

  test(
    'cache: single-flight, noCache menggantikan, transaksi tidak di-cache',
    () async {
      final clock = _Clock();
      var n = 0;
      final inner = FakeFinanceRepository(
        onSummary: (_, _) async {
          n++;
          return summaryEnvelope();
        },
        onTransactions: (_, _, _) async => transactionsEnvelope(),
        onPortfolio: (_) async => portfolioEnvelope(),
      );
      final cache = CachingFinanceRepository(inner, now: clock.call);
      await Future.wait([
        cache.summary(FinancePeriod.thisMonth),
        cache.summary(FinancePeriod.thisMonth),
        cache.summary(FinancePeriod.thisMonth),
      ]);
      expect(n, 1);
      await cache.summary(FinancePeriod.thisMonth, noCache: true);
      expect(n, 2);
      await cache.summary(FinancePeriod.thisMonth);
      expect(n, 2);
      await cache.transactions(FinancePeriod.thisMonth);
      await cache.transactions(FinancePeriod.thisMonth);
      expect(inner.calls.where((c) => c.startsWith('tx:')), hasLength(2));
    },
  );

  test('cache: respons basi setelah sesi berganti tidak ditulis', () async {
    final gate = <void Function()>[];
    var n = 0;
    final inner = FakeFinanceRepository(
      onSummary: (_, _) async {
        n++;
        await Future<void>.delayed(Duration.zero);
        return summaryEnvelope();
      },
    );
    final cache = CachingFinanceRepository(inner);
    final pending = cache.summary(FinancePeriod.thisMonth);
    cache.dispose(); // logout / ganti sesi
    await expectLater(pending, throwsA(isA<ApiFailure>()));
    expect(gate, isEmpty);
    // Instance yang sama tidak menyajikan data lama.
    await cache.summary(FinancePeriod.thisMonth);
    expect(n, 2);
  });

  group('K3: mata Home per layar', () {
    testWidgets('keluar dari Home lewat tab → tersamar lagi', (tester) async {
      final p = await _pump(tester);
      for (final route in [
        AppRoutes.planner,
        AppRoutes.chat,
        AppRoutes.activity,
        AppRoutes.more,
      ]) {
        p.c.read(routerProvider).go(AppRoutes.home);
        await tester.pumpAndSettle();
        p.c.read(homeFinanceHiddenProvider.notifier).reveal();
        expect(p.c.read(homeFinanceHiddenProvider), isFalse, reason: route);
        p.c.read(routerProvider).go(route);
        await tester.pumpAndSettle();
        expect(p.c.read(homeFinanceHiddenProvider), isTrue, reason: route);
      }
    });

    testWidgets('rute detail di atas Home (push) → tersamar lagi', (
      tester,
    ) async {
      final p = await _pump(tester);
      for (final route in [
        AppRoutes.finance,
        AppRoutes.financePortfolio,
        AppRoutes.settings,
      ]) {
        p.c.read(routerProvider).go(AppRoutes.home);
        await tester.pumpAndSettle();
        p.c.read(homeFinanceHiddenProvider.notifier).reveal();
        unawaited(p.c.read(routerProvider).push(route));
        await tester.pumpAndSettle();
        expect(p.c.read(homeFinanceHiddenProvider), isTrue, reason: route);
      }
    });

    testWidgets('kembali ke Home tidak membuka angka otomatis', (tester) async {
      final p = await _pump(tester);
      p.c.read(homeFinanceHiddenProvider.notifier).reveal();
      p.c.read(routerProvider).go(AppRoutes.more);
      await tester.pumpAndSettle();
      p.c.read(routerProvider).go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(p.c.read(homeFinanceHiddenProvider), isTrue);
    });

    testWidgets('tetap terlihat selama masih di Home', (tester) async {
      final p = await _pump(tester);
      p.c.read(homeFinanceHiddenProvider.notifier).reveal();
      await tester.pumpAndSettle();
      expect(p.c.read(homeFinanceHiddenProvider), isFalse);
    });

    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      testWidgets('App ke background ($s) → tersamar', (tester) async {
        final p = await _pump(tester);
        p.c.read(homeFinanceHiddenProvider.notifier).reveal();
        final binding = tester.binding;
        const down = [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ];
        final path = down.sublist(0, down.indexOf(s) + 1);
        path.forEach(binding.handleAppLifecycleStateChanged);
        await tester.pump();
        expect(p.c.read(homeFinanceHiddenProvider), isTrue);
        // Kembali aktif tidak membuka angka otomatis.
        path.reversed.skip(1).forEach(binding.handleAppLifecycleStateChanged);
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        expect(p.c.read(homeFinanceHiddenProvider), isTrue);
      });
    }

    testWidgets('logout / 401 → tersamar, data Home dibuang', (tester) async {
      final p = await _pump(tester);
      await _revealHome(tester, p.c);
      expect(p.c.read(homeFinanceSummaryProvider).data, isNotNull);
      await p.c.read(sessionProvider.notifier).onUnauthorized();
      await tester.pumpAndSettle();
      expect(p.c.read(homeFinanceHiddenProvider), isTrue);
      expect(p.c.read(homeFinanceSummaryProvider).data, isNull);
      expect(p.c.read(homeFinancePortfolioProvider).data, isNull);
    });

    testWidgets('respons Home yang datang setelah logout diabaikan', (
      tester,
    ) async {
      final gate = Completer<ReadEnvelope<SummaryPayload>>();
      final repo = FakeFinanceRepository(
        onSummary: (_, _) => gate.future,
        onPortfolio: (_) async => portfolioEnvelope(),
      );
      final p = await _pump(tester, repo: repo);
      final pending = p.c.read(homeFinanceSummaryProvider.notifier).reveal();
      await tester.pump();
      await p.c.read(sessionProvider.notifier).onUnauthorized();
      await tester.pumpAndSettle();
      gate.complete(summaryEnvelope());
      await pending;
      await tester.pumpAndSettle();
      expect(p.c.read(homeFinanceSummaryProvider).data, isNull);
      expect(p.c.read(homeFinanceHiddenProvider), isTrue);
    });

    testWidgets('mata Home dan mata Finance saling lepas', (tester) async {
      final p = await _pump(tester);
      p.c.read(homeFinanceHiddenProvider.notifier).reveal();
      expect(p.c.read(financeHiddenProvider), isTrue);
      p.c.read(financeHiddenProvider.notifier).reveal();
      p.c.read(homeFinanceHiddenProvider.notifier).conceal();
      expect(p.c.read(financeHiddenProvider), isFalse);
      // Finance ↔ Detail tetap berbagi status seperti app-v0.4.0.
      p.c.read(routerProvider).go(AppRoutes.finance);
      await tester.pumpAndSettle();
      expect(p.c.read(financeHiddenProvider), isFalse);
      expect(p.c.read(homeFinanceHiddenProvider), isTrue);
    });
  });

  testWidgets('S08: PrivateMoney bawaan tetap membaca financeHiddenProvider', (
    tester,
  ) async {
    final p = await _pump(tester);
    p.c.read(routerProvider).go(AppRoutes.finance);
    await tester.pumpAndSettle();
    // Angka asli tidak tampil selama mata Finance tersamar, walau mata Home
    // dibuka.
    p.c.read(homeFinanceHiddenProvider.notifier).reveal();
    await tester.pump();
    expect(find.textContaining('7.389.696.520'), findsNothing);
    p.c.read(financeHiddenProvider.notifier).reveal();
    await tester.pump();
    expect(find.textContaining('7.389.696.520'), findsWidgets);
  });
}
