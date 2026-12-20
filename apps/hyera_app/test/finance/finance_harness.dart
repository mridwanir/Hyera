import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/app/router.dart';
import 'package:hyera_app/core/preferences/bool_preference.dart';
import 'package:hyera_app/core/theme/aurora_effects.dart';
import 'package:hyera_app/features/demo/sample_mode.dart';
import 'package:hyera_app/features/finance/application/finance_controllers.dart';
import 'package:hyera_app/features/finance/data/finance_repository.dart';
import 'package:hyera_app/features/finance/data/sample_finance_repository.dart';
import 'package:hyera_app/features/home/presentation/home_screen.dart';

import '../helpers/test_overrides.dart';
import 'fake_finance_repository.dart';

/// Repository palsu dengan jawaban fixture untuk semua endpoint.
FakeFinanceRepository defaultRepo() => FakeFinanceRepository(
  onSummary: (_, _) async => summaryEnvelope(),
  onTransactions: (_, _, _) async => transactionsEnvelope(),
  onTransaction: (_) async => transactionEnvelope(),
  onPortfolio: (_) async => portfolioEnvelope(),
);

class Pumped {
  Pumped(this.container, this.repo);

  final ProviderContainer container;
  final FakeFinanceRepository repo;
}

/// Menjalankan HyeraApp (mock, sudah login) lalu membuka S08 Finance.
Future<Pumped> pumpFinance(
  WidgetTester tester, {
  FakeFinanceRepository? repo,
  bool financeRead = true,
  bool sample = false,
  bool openFinance = true,
  Brightness brightness = Brightness.light,
  Size size = const Size(400, 1600),
  double textScale = 1,
  bool reduceEffects = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final backend = TestBackend(financeRead: financeRead);
  await tester.runAsync(backend.signIn);
  final fake = repo ?? defaultRepo();
  final container = ProviderContainer(
    overrides: [
      ...backend.overrides,
      boolPreferenceStoreProvider.overrideWithValue(
        InMemoryBoolPreferenceStore({
          if (sample) sampleModeKey: true,
          if (reduceEffects) reduceEffectsKey: true,
        }),
      ),
      if (!sample) financeRepositoryProvider.overrideWithValue(fake),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  if (openFinance) {
    container.read(routerProvider).go(AppRoutes.finance);
    await tester.pumpAndSettle();
  }
  return Pumped(container, fake);
}

/// Seperti [pumpFinance] tetapi menimpa lapisan **mentah**
/// (`financeBackendRepositoryProvider`), sehingga cache bersama Home/S08 aktif.
/// Tetap di Home (tidak membuka S08).
Future<Pumped> pumpFinanceBackend(
  WidgetTester tester,
  FakeFinanceRepository fake, {
  bool financeRead = true,
  bool sample = false,
  Brightness brightness = Brightness.light,
  Size size = const Size(400, 1600),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final backend = TestBackend(financeRead: financeRead);
  await tester.runAsync(backend.signIn);
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      ...backend.overrides,
      boolPreferenceStoreProvider.overrideWithValue(
        InMemoryBoolPreferenceStore({if (sample) sampleModeKey: true}),
      ),
      if (!sample) financeBackendRepositoryProvider.overrideWithValue(fake),
      // Sapaan Home bergantung jam; kunci supaya golden tidak berubah per jam.
      homeClockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 9)),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  return Pumped(container, fake);
}

/// Meneruskan semua panggilan ke [inner] sambil mencatatnya.
FakeFinanceRepository delegating(FinanceRepository inner) =>
    FakeFinanceRepository(
      onSummary: (p, _) => inner.summary(p),
      onTransactions: (p, c, _) => inner.transactions(p, cursor: c),
      onTransaction: inner.transaction,
      onPortfolio: (_) => inner.portfolio(),
    );

/// Fixture Mode contoh (§9) lewat repository palsu, untuk uji tanpa menyalakan
/// Mode contoh.
FakeFinanceRepository sampleFixtureRepo() =>
    delegating(SampleFinanceRepository());
