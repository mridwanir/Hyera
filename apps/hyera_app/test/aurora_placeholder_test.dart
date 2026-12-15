// app-v0.3.0 S6: layar tanpa sumber data (VQA-62).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/backend/repository_providers.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/overview/presentation/soon_card.dart';

import 'helpers/counting_repository.dart';
import 'helpers/test_overrides.dart';

Future<CountingRepository> _pumpApp(
  WidgetTester tester, {
  double w = 400,
  double h = 1400,
  double scale = 1,
}) async {
  tester.view.physicalSize = Size(w, h);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final backend = TestBackend();
  await tester.runAsync(backend.signIn);
  final repo = CountingRepository(backend.repo);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...backend.overrides,
        hyeraRepositoryProvider.overrideWithValue(repo),
      ],
      child: const HyeraApp(),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Tanpa angka, skeleton, progres, atau badge.
void _expectHonest(WidgetTester tester, int cards) {
  expect(find.byType(SoonCard), findsNWidgets(cards));
  expect(find.textContaining(RegExp(r'\d')), findsNothing);
  expect(find.byType(CircularProgressIndicator), findsNothing);
  expect(find.byType(LinearProgressIndicator), findsNothing);
  expect(find.byType(Badge), findsNothing);
}

const _modules = ['Finance', 'Knowledge', 'Goals & Projects', 'Action History'];

void main() {
  testWidgets('Planner, Activity, More, detail: nol panggilan baru', (
    tester,
  ) async {
    final repo = await _pumpApp(tester);
    final before = repo.calls.length;

    await _tap(tester, find.byKey(NavKeys.planner));
    _expectHonest(tester, 3);
    expect(find.text('Buka Chat'), findsNWidgets(2));
    await _tap(tester, find.byKey(NavKeys.activity));
    _expectHonest(tester, 1);
    expect(find.text('Buka Chat'), findsNothing);
    await _tap(tester, find.byKey(NavKeys.more));
    expect(find.text('Segera hadir'), findsNWidgets(4));
    for (final module in _modules) {
      await _tap(tester, find.text(module));
      _expectHonest(tester, 1);
      expect(find.byKey(NavKeys.home), findsNothing);
      await _tap(tester, find.byKey(NavKeys.back));
    }
    expect(repo.calls.length, before, reason: repo.calls.join(','));
  });

  for (final w in [320.0, 360.0]) {
    testWidgets('${w.toInt()} dp teks 2,0 tanpa overflow', (tester) async {
      await _pumpApp(tester, w: w, h: 640, scale: 2);
      for (final key in [NavKeys.planner, NavKeys.activity, NavKeys.more]) {
        await _tap(tester, find.byKey(key));
        await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$key');
      }
    });
  }
}
