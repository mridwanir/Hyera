import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/theme/app_theme.dart';
import 'package:hyera_app/core/theme/app_tokens.dart';
import 'package:hyera_app/core/theme/sanctuary_theme.dart';
import 'package:hyera_app/core/theme/theme_mode_provider.dart';

double _lin(double c) =>
    c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color c) =>
    0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);

double contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

typedef _Pair = (String name, Color fg, Color bg, double min);

List<_Pair> _palettePairs(SanctuaryPalette p) => [
  ('text/background', p.text, p.background, 4.5),
  ('textMuted/background', p.textMuted, p.background, 4.5),
  ('text/surface', p.text, p.surface, 4.5),
  ('textMuted/surface', p.textMuted, p.surface, 4.5),
  ('text/surfaceElevated', p.text, p.surfaceElevated, 4.5),
  ('onPrimary/primary', p.onPrimary, p.primary, 4.5),
  ('primary/background', p.primary, p.background, 4.5),
  ('outlineStrong/background', p.outlineStrong, p.background, 3),
  ('focus/surface', p.focus, p.surface, 3),
  ('success/background', p.success, p.background, 4.5),
  ('warning/background', p.warning, p.background, 4.5),
  ('error/background', p.error, p.background, 4.5),
  ('info/background', p.info, p.background, 4.5),
  // app-design-v1.1 (4 token container baru, VD-B13).
  (
    'onErrorContainer/errorContainer',
    p.onErrorContainer,
    p.errorContainer,
    4.5,
  ),
  (
    'onWarningContainer/warningContainer',
    p.onWarningContainer,
    p.warningContainer,
    4.5,
  ),
  ('error/errorContainer (ikon)', p.error, p.errorContainer, 3),
  ('warning/warningContainer (ikon)', p.warning, p.warningContainer, 3),
];

List<_Pair> _schemePairs(ColorScheme s) => [
  ('onSurface/surface', s.onSurface, s.surface, 4.5),
  ('onSurfaceVariant/surface', s.onSurfaceVariant, s.surface, 4.5),
  (
    'onSurfaceVariant/surfaceContainer',
    s.onSurfaceVariant,
    s.surfaceContainer,
    4.5,
  ),
  ('onPrimary/primary', s.onPrimary, s.primary, 4.5),
  (
    'onPrimaryContainer/primaryContainer',
    s.onPrimaryContainer,
    s.primaryContainer,
    4.5,
  ),
  ('onSecondary/secondary', s.onSecondary, s.secondary, 4.5),
  (
    'onSecondaryContainer/secondaryContainer',
    s.onSecondaryContainer,
    s.secondaryContainer,
    4.5,
  ),
  ('onTertiary/tertiary', s.onTertiary, s.tertiary, 4.5),
  (
    'onTertiaryContainer/tertiaryContainer',
    s.onTertiaryContainer,
    s.tertiaryContainer,
    4.5,
  ),
  ('onError/error', s.onError, s.error, 4.5),
  (
    'onErrorContainer/errorContainer',
    s.onErrorContainer,
    s.errorContainer,
    4.5,
  ),
  (
    'onInverseSurface/inverseSurface',
    s.onInverseSurface,
    s.inverseSurface,
    4.5,
  ),
  ('outline/surface', s.outline, s.surface, 3),
];

void main() {
  group('pemetaan token → ColorScheme', () {
    for (final p in [SanctuaryPalette.light, SanctuaryPalette.dark]) {
      final name = p.brightness.name;
      test('$name: peran utama sama dengan design-tokens.json', () {
        final s = AppTheme.colorSchemeFor(p);
        expect(s.brightness, p.brightness);
        expect(s.primary, p.primary);
        expect(s.onPrimary, p.onPrimary);
        expect(s.surface, p.surface);
        expect(s.onSurface, p.text);
        expect(s.onSurfaceVariant, p.textMuted);
        expect(s.error, p.error);
        expect(s.outline, p.outlineStrong);
        expect(s.outlineVariant, p.border);
        final theme = p.brightness == Brightness.dark
            ? AppTheme.dark()
            : AppTheme.light();
        expect(theme.scaffoldBackgroundColor, p.background);
        expect(theme.colorScheme.primary, p.primary);
        expect(theme.extension<SanctuaryTheme>(), isNotNull);
        // app-design-v1.1: container dari token, bukan turunan lokal.
        expect(s.errorContainer, p.errorContainer);
        expect(s.onErrorContainer, p.onErrorContainer);
        final ext = theme.extension<SanctuaryTheme>()!;
        expect(ext.warning, p.warning);
        expect(ext.warningContainer, p.warningContainer);
        expect(ext.onWarningContainer, p.onWarningContainer);
      });
    }

    test('nilai kunci light/dark persis dari design-tokens.json', () {
      expect(SanctuaryPalette.light.primary, const Color(0xFF7055BC));
      expect(SanctuaryPalette.light.background, const Color(0xFFFFF8F6));
      expect(SanctuaryPalette.dark.primary, const Color(0xFFB8A5F5));
      expect(SanctuaryPalette.dark.background, const Color(0xFF1C1726));
    });

    test('token lama tidak berubah', () {
      expect(AppSpacing.xs, 4);
      expect(AppSpacing.sm, 8);
      expect(AppSpacing.md, 16);
      expect(AppSpacing.lg, 24);
      expect(AppSpacing.xl, 32);
      expect(AppRadius.sm, 8);
      expect(AppRadius.md, 12);
      expect(AppRadius.lg, 20);
      expect(AppSizes.minTouchTarget, 48);
      expect(AppSizes.wideLayoutBreakpoint, 840);
      expect(AppSizes.maxContentWidth, 720);
    });
  });

  group('kontras pasangan solid (VQA-06)', () {
    for (final p in [SanctuaryPalette.light, SanctuaryPalette.dark]) {
      for (final (name, fg, bg, min) in _palettePairs(p)) {
        test('${p.brightness.name} $name ≥ $min', () {
          expect(contrast(fg, bg), greaterThanOrEqualTo(min));
        });
      }
      for (final (name, fg, bg, min) in _schemePairs(
        AppTheme.colorSchemeFor(p),
      )) {
        test('${p.brightness.name} scheme $name ≥ $min', () {
          expect(contrast(fg, bg), greaterThanOrEqualTo(min));
        });
      }
    }
  });

  group('SanctuaryTheme ThemeExtension', () {
    test('copyWith mengganti satu field dan menjaga sisanya', () {
      final a = SanctuaryTheme.light;
      final b = a.copyWith(halo: const Color(0xFF123456));
      expect(b.halo, const Color(0xFF123456));
      expect(b.cloud, a.cloud);
      expect(b.backgroundGradient, a.backgroundGradient);
    });

    test('lerp t=0 dan t=1 mengembalikan ujung', () {
      final a = SanctuaryTheme.light;
      final b = SanctuaryTheme.dark;
      expect(a.lerp(b, 0).cloud, a.cloud);
      expect(a.lerp(b, 1).cloud, b.cloud);
      expect(a.lerp(b, 1).glassSurface, b.glassSurface);
      expect(a.lerp(null, 0.5), a);
    });

    test('glass semi-transparan, bukan opak penuh', () {
      expect(SanctuaryTheme.light.glassSurface.a, lessThan(1));
      expect(SanctuaryTheme.dark.glassSurface.a, lessThan(1));
    });
  });

  testWidgets('ganti tema tanpa restart (VQA-07)', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ref.watch(themeModeProvider),
            home: Builder(
              builder: (context) => Scaffold(
                body: Text(
                  'x',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Color primary() => tester.widget<Text>(find.text('x')).style!.color!;
    container.read(themeModeProvider.notifier).set(ThemeMode.light);
    await tester.pumpAndSettle();
    expect(primary(), SanctuaryPalette.light.primary);
    container.read(themeModeProvider.notifier).set(ThemeMode.dark);
    await tester.pumpAndSettle();
    expect(primary(), SanctuaryPalette.dark.primary);
    expect(
      tester
          .element(find.text('x'))
          .findAncestorWidgetOfExactType<MaterialApp>(),
      isNotNull,
    );
  });
}
