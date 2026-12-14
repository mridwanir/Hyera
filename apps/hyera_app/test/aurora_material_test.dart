// app-v0.3.0 S4: material (brief §2, VQA-61) dan "Kurangi efek".

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/preferences/bool_preference.dart';
import 'package:hyera_app/core/theme/app_tokens.dart';
import 'package:hyera_app/core/theme/aurora_effects.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';

import 'helpers/navigation.dart';
import 'helpers/test_overrides.dart';

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  BoolPreferenceStore? store,
}) async {
  final backend = TestBackend();
  await tester.runAsync(backend.signIn);
  final container = ProviderContainer(
    overrides: [
      ...backend.overrides,
      if (store != null) boolPreferenceStoreProvider.overrideWithValue(store),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (x > y ? x + 0.05 : y + 0.05) / (x > y ? y + 0.05 : x + 0.05);
}

void main() {
  testWidgets('frosted menyala bawaan, lewat satu grup backdrop', (
    tester,
  ) async {
    await _pumpApp(tester);
    final filters = find.byType(BackdropFilter);
    expect(filters, findsWidgets);
    // Nav + paling banyak 4 kartu.
    expect(filters.evaluate().length, lessThanOrEqualTo(5));
    for (final e in filters.evaluate()) {
      expect(e.findAncestorWidgetOfExactType<BackdropGroup>(), isNotNull);
    }
  });

  testWidgets('Chat tanpa blur', (tester) async {
    await _pumpApp(tester);
    await goTo(tester, NavTarget.chat);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('"Kurangi efek" → solid penuh dan tersimpan', (tester) async {
    final store = InMemoryBoolPreferenceStore();
    await _pumpApp(tester, store: store);
    await goTo(tester, NavTarget.settings);
    await tester.tap(find.text('Kurangi efek'));
    await tester.pumpAndSettle();
    expect(await store.read(reduceEffectsKey), isTrue);
    await goTo(tester, NavTarget.home);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('tersimpan hidup → solid sejak dibuka', (tester) async {
    await _pumpApp(
      tester,
      store: InMemoryBoolPreferenceStore({reduceEffectsKey: true}),
    );
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('kontras tinggi platform → solid', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(highContrast: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _pumpApp(tester);
    expect(find.byKey(NavKeys.home), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  for (final p in [SanctuaryPalette.light, SanctuaryPalette.dark]) {
    test('kontras atmosfer dan frosted ${p.brightness.name} ≥ 4,5', () {
      final opacity = p.brightness == Brightness.dark
          ? SanctuaryEffects.surfaceOpacityDark
          : SanctuaryEffects.surfaceOpacityLight;
      // Langsung di atas gradient hanya `text`.
      for (final bg in [p.auroraMist, p.auroraBloom, p.surfaceElevated]) {
        expect(_contrast(p.text, bg), greaterThanOrEqualTo(4.5));
      }
      for (final under in [
        p.surfaceElevated,
        p.auroraMist,
        p.auroraBloom,
        p.accent,
      ]) {
        // Komposit tanpa blur.
        final bg = Color.alphaBlend(
          p.surface.withValues(alpha: opacity),
          under,
        );
        for (final fg in [p.text, p.textMuted, p.primary, p.error]) {
          expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5));
        }
      }
    });
  }
}
