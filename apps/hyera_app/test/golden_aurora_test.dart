// Golden layar baru app-v0.3.0. Data sintetis, jam tetap 09:00, font Ahem.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/preferences/bool_preference.dart';
import 'package:hyera_app/core/theme/aurora_effects.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/demo/sample_mode.dart';
import 'package:hyera_app/features/home/presentation/home_screen.dart';

import 'helpers/test_overrides.dart';

Future<void> _pump(
  WidgetTester tester,
  Brightness brightness, {
  Map<String, bool>? preferences,
}) async {
  tester.view.physicalSize = const Size(720, 1560);
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });
  final backend = TestBackend();
  await tester.runAsync(backend.signIn);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...backend.overrides,
        if (preferences != null)
          boolPreferenceStoreProvider.overrideWithValue(
            InMemoryBoolPreferenceStore(preferences),
          ),
        homeClockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 9)),
      ],
      child: const HyeraApp(),
    ),
  );
  await tester.pumpAndSettle();
  await _settle(tester);
}

/// Beri waktu nyata agar PNG persona selesai didecode sebelum difoto.
Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 400)),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> _expect(String name) =>
    expectLater(find.byType(HyeraApp), matchesGoldenFile('goldens/$name.png'));

void main() {
  for (final b in Brightness.values) {
    final t = b.name;

    testWidgets('golden drawer $t', (tester) async {
      await _pump(tester, b);
      await _tap(tester, NavKeys.chat);
      await _tap(tester, NavKeys.menu);
      await _settle(tester);
      await _expect('drawer_$t');
    });

    testWidgets('golden Planner $t', (tester) async {
      await _pump(tester, b);
      await _tap(tester, NavKeys.planner);
      await _expect('planner_$t');
    });

    testWidgets('golden Home mode contoh $t', (tester) async {
      await _pump(tester, b, preferences: {sampleModeKey: true});
      await _expect('home_sample_$t');
    });

    testWidgets('golden Home Kurangi efek $t', (tester) async {
      await _pump(tester, b, preferences: {reduceEffectsKey: true});
      await _expect('home_reduced_$t');
    });

    testWidgets('golden More $t', (tester) async {
      await _pump(tester, b);
      await _tap(tester, NavKeys.more);
      await _expect('more_$t');
    });
  }
}
