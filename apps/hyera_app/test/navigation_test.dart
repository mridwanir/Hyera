import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/app/router.dart';
import 'package:hyera_app/core/widgets/aurora_shell.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';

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

void main() {
  testWidgets('navigasi Home -> Chat -> Settings -> Home', (tester) async {
    await _pumpApp(tester);
    expect(find.byType(HyeraNavBar), findsOneWidget);
    expect(find.textContaining('Selamat '), findsOneWidget);

    await tester.tap(find.byKey(NavKeys.chat));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pesan'), findsOneWidget);
    // R8: Chat layar penuh di HP, keluar lewat ←.
    expect(find.byType(HyeraNavBar), findsNothing);

    await goTo(tester, NavTarget.settings);
    expect(find.text('Tema'), findsOneWidget);

    await goTo(tester, NavTarget.home);
    expect(find.textContaining('Selamat '), findsOneWidget);
  });

  testWidgets('"Lanjutkan di Chat" di Home pindah ke Chat', (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(find.byKey(NavKeys.homeContinue), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(NavKeys.homeContinue));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pesan'), findsOneWidget);
  });

  testWidgets('rute tidak dikenal menampilkan 404 dan bisa kembali', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(routerProvider).go('/tidak-ada');
    await tester.pumpAndSettle();
    expect(find.text('Halaman tidak ditemukan'), findsWidgets);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Selamat '), findsOneWidget);
  });

  testWidgets('layar lebar memakai NavigationRail', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpApp(tester);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(HyeraNavBar), findsNothing);
  });

  testWidgets('pilihan tema Gelap mengubah themeMode', (tester) async {
    await _pumpApp(tester);
    await goTo(tester, NavTarget.settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('target sentuh navigasi minimal 48dp', (tester) async {
    await _pumpApp(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });
}
