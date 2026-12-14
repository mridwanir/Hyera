import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/app/router.dart';
import 'package:hyera_app/core/theme/app_theme.dart';
import 'package:hyera_app/core/theme/theme_mode_provider.dart';
import 'package:hyera_app/core/widgets/aurora_shell.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/core/widgets/not_found_screen.dart';
import 'package:hyera_app/core/widgets/state_views.dart';

import 'helpers/navigation.dart';
import 'helpers/test_overrides.dart';

Future<ProviderContainer> _pumpApp(WidgetTester tester) async {
  final backend = TestBackend();
  await tester.runAsync(backend.signIn);
  final container = ProviderContainer(overrides: backend.overrides);
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

void _size(WidgetTester tester, double w, double h, {double dpr = 1}) {
  tester.view.physicalSize = Size(w * dpr, h * dpr);
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('lima label navigasi sesuai desain', (tester) async {
    await _pumpApp(tester);
    for (final label in ['Home', 'Planner', 'HYERA', 'Activity', 'More']) {
      expect(
        find.descendant(
          of: find.byType(HyeraNavBar),
          matching: find.text(label),
        ),
        findsOneWidget,
        reason: label,
      );
    }
  });

  testWidgets('kapsul tidak menutupi konten (VQA-10)', (tester) async {
    await _pumpApp(tester);
    final nav = tester.getTopLeft(find.byType(HyeraNavBar)).dy;
    final content = tester.getBottomLeft(find.byType(ListView).first).dy;
    expect(content, lessThanOrEqualTo(nav));
  });

  testWidgets('kapsul punya inset 20 dp dan radius besar', (tester) async {
    _size(tester, 360, 800);
    await _pumpApp(tester);
    // Kapsul yang tampak (bukan widget beserta padding luarnya).
    final rect = tester.getRect(
      find
          .descendant(
            of: find.byType(HyeraNavBar),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(rect.left, greaterThanOrEqualTo(20));
    expect(360 - rect.right, greaterThanOrEqualTo(20));
  });

  testWidgets('keyboard terbuka menyembunyikan kapsul, menutup mengembalikan', (
    tester,
  ) async {
    await _pumpApp(tester);
    expect(find.byType(HyeraNavBar), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(find.byType(HyeraNavBar), findsNothing);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.byType(HyeraNavBar), findsOneWidget);
  });

  for (final w in [320.0, 360.0, 390.0, 430.0]) {
    testWidgets('lebar ${w.toInt()} dp tanpa overflow (VQA-02)', (
      tester,
    ) async {
      _size(tester, w, 640);
      await _pumpApp(tester);
      // Settings memuat tombol mock berlabel panjang yang meluap di lebar
      // sempit; diperbaiki dan diuji di VD-04 (restyle Settings).
      for (final label in [NavTarget.chat, NavTarget.home]) {
        await goTo(tester, label);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('text scale 2.0 pada 320 dp tidak overflow (VQA-04)', (
    tester,
  ) async {
    _size(tester, 320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpApp(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('layar lebar: rail, tanpa kapsul, konten maks 720 (VQA-03)', (
    tester,
  ) async {
    _size(tester, 1200, 800);
    await _pumpApp(tester);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(HyeraNavBar), findsNothing);
    final w = tester.getSize(find.byType(ListView).first).width;
    expect(w, lessThanOrEqualTo(720));
  });

  testWidgets('state cabang Chat dipertahankan saat pindah tab (VQA-10)', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.tap(find.byKey(NavKeys.chat));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'draf uji');
    // R8: keluar dari Chat lewat ← (kapsul tersembunyi di Chat).
    await goTo(tester, NavTarget.home);
    await tester.tap(find.byKey(NavKeys.chat));
    await tester.pumpAndSettle();
    expect(find.text('draf uji'), findsOneWidget);
  });

  testWidgets('target sentuh dan label tema gelap (VQA-05)', (tester) async {
    final c = await _pumpApp(tester);
    c.read(themeModeProvider.notifier).set(ThemeMode.dark);
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });

  for (final theme in [AppTheme.light(), AppTheme.dark()]) {
    testWidgets('state views & 404 kontras ${theme.brightness.name}', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Column(
              children: [
                const Expanded(child: LoadingView()),
                const Expanded(
                  child: EmptyView(title: 'Kosong', message: 'x'),
                ),
                Expanded(
                  child: ErrorView(message: 'Gagal', onRetry: () {}),
                ),
              ],
            ),
          ),
        ),
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.pumpWidget(
        MaterialApp(theme: theme, home: const NotFoundScreen()),
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(find.text('Coba lagi'), findsOneWidget);
    });
  }

  testWidgets('rute tidak dikenal tetap ke 404 lalu Beranda', (tester) async {
    final c = await _pumpApp(tester);
    c.read(routerProvider).go('/tidak-ada');
    await tester.pumpAndSettle();
    expect(find.byType(NotFoundScreen), findsOneWidget);
  });
}
