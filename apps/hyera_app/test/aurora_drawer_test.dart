// app-v0.3.0 S3: drawer Chat (VQA-65). Data sintetis.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/app/router.dart';
import 'package:hyera_app/core/widgets/hyera_drawer.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/overview/presentation/module_screen.dart';

import 'helpers/test_overrides.dart';

Future<(TestBackend, ProviderContainer)> _pumpChat(WidgetTester tester) async {
  final backend = TestBackend();
  await tester.runAsync(backend.signIn);
  final container = ProviderContainer(overrides: backend.overrides);
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(NavKeys.chat));
  await tester.pumpAndSettle();
  return (backend, container);
}

String _location(ProviderContainer c) =>
    c.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(NavKeys.menu));
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String label) async {
  final entry = find.descendant(
    of: find.byType(HyeraDrawer),
    matching: find.text(label),
  );
  await tester.scrollUntilVisible(
    entry,
    120,
    scrollable: find.descendant(
      of: find.byType(HyeraDrawer),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(entry);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Back menutup drawer dulu; draf dan kutipan tetap', (
    tester,
  ) async {
    final (_, c) = await _pumpChat(tester);
    await tester.enterText(find.byType(TextField), 'draf drawer');
    await tester.pump();
    await _openMenu(tester);
    expect(find.byType(HyeraDrawer), findsOneWidget);
    // Keyboard ditutup.
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HyeraDrawer), findsNothing);
    expect(_location(c), AppRoutes.chat);
    expect(find.text('draf drawer'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
    final menu = tester.widget<IconButton>(find.byKey(NavKeys.menu));
    expect(menu.focusNode!.hasFocus, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_location(c), AppRoutes.home);
  });

  testWidgets('asal Planner: Back menutup drawer, lalu ke Planner', (
    tester,
  ) async {
    final (_, c) = await _pumpChat(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(NavKeys.planner));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(NavKeys.chat));
    await tester.pumpAndSettle();
    await _openMenu(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HyeraDrawer), findsNothing);
    expect(_location(c), AppRoutes.chat);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_location(c), AppRoutes.planner);
  });

  testWidgets('tanpa geser dari tepi', (tester) async {
    await _pumpChat(tester);
    await tester.dragFrom(const Offset(2, 300), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(find.byType(HyeraDrawer), findsNothing);
  });

  for (final (label, path) in [
    ('Home', AppRoutes.home),
    ('Planner', AppRoutes.planner),
    ('Activity', AppRoutes.activity),
  ]) {
    testWidgets('$label: tujuan akar menutup Chat', (tester) async {
      final (_, c) = await _pumpChat(tester);
      await _openMenu(tester);
      await _choose(tester, label);
      expect(_location(c), path);
      expect(find.byType(HyeraDrawer), findsNothing);
    });
  }

  for (final label in [
    'Finance',
    'Knowledge',
    'Goals & Projects',
    'Action History',
    'Pengaturan',
  ]) {
    testWidgets('$label: layar detail, Back kembali ke Chat', (tester) async {
      final (backend, c) = await _pumpChat(tester);
      await tester.enterText(find.byType(TextField), 'draf tetap');
      await _openMenu(tester);
      await _choose(tester, label);
      if (label != 'Pengaturan') {
        expect(find.byType(ModuleScreen), findsOneWidget);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_location(c), AppRoutes.chat);
      expect(find.byType(HyeraDrawer), findsNothing);
      expect(find.text('draf tetap'), findsOneWidget);
      expect(backend.repo.storedMessageCount, 0);
    });
  }

  testWidgets('entri Chat hanya menutup drawer', (tester) async {
    final (_, c) = await _pumpChat(tester);
    await _openMenu(tester);
    await _choose(tester, 'Chat');
    expect(find.byType(HyeraDrawer), findsNothing);
    expect(_location(c), AppRoutes.chat);
  });

  testWidgets('320 dp teks 2,0: scrim ≥ 56, tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await _pumpChat(tester);
    await _openMenu(tester);
    expect(
      tester.getSize(find.byType(Drawer)).width,
      lessThanOrEqualTo(320 - 56),
    );
    expect(tester.takeException(), isNull);
  });
}
