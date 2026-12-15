// app-v0.3.0 S5: Home H4 produksi dan draf bersama (VQA-63).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/session/session_controller.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/chat/presentation/chat_draft.dart';
import 'package:hyera_app/features/overview/presentation/soon_card.dart';

import 'helpers/navigation.dart';
import 'helpers/test_overrides.dart';

Future<(TestBackend, ProviderContainer)> _pumpApp(
  WidgetTester tester, {
  double w = 400,
  double h = 1600,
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
  final container = ProviderContainer(overrides: backend.overrides);
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  return (backend, container);
}

/// Kotak tulis yang sedang terlihat.
String _visibleText(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

void main() {
  testWidgets('tiga kartu "Segera hadir", tanpa angka dan tanpa mic', (
    tester,
  ) async {
    await _pumpApp(tester);
    expect(find.byType(SoonCard), findsNWidgets(3));
    expect(find.text('Segera hadir'), findsNWidgets(3));
    expect(find.text('Buka Chat'), findsOneWidget);
    expect(find.textContaining('Rp'), findsNothing);
    expect(find.byTooltip('Rekam voice note'), findsNothing);
  });

  testWidgets('"Buka Chat" tidak mengisi atau mengirim', (tester) async {
    final (backend, _) = await _pumpApp(tester);
    await tester.tap(find.text('Buka Chat'));
    await tester.pumpAndSettle();
    expect(_visibleText(tester), isEmpty);
    expect(backend.repo.storedMessageCount, 0);
  });

  testWidgets('satu draf: Home → Chat → Home, tidak pernah terkirim sendiri', (
    tester,
  ) async {
    final (backend, _) = await _pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'dari home');
    await tester.tap(find.byKey(NavKeys.homeContinue));
    await tester.pumpAndSettle();
    expect(_visibleText(tester), 'dari home');
    await tester.enterText(find.byType(TextField), 'diubah di chat');
    await goTo(tester, NavTarget.home);
    expect(_visibleText(tester), 'diubah di chat');
    expect(backend.repo.storedMessageCount, 0);
  });

  testWidgets('Kirim di Chat mengosongkan draf Home juga', (tester) async {
    final (backend, _) = await _pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'Halo');
    await tester.tap(find.byKey(NavKeys.homeContinue));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();
    await goTo(tester, NavTarget.home);
    expect(_visibleText(tester), isEmpty);
    expect(backend.repo.storedMessageCount, greaterThan(0));
  });

  testWidgets('keluar akun membersihkan draf', (tester) async {
    final (_, c) = await _pumpApp(tester);
    await tester.enterText(find.byType(TextField), 'rahasia');
    await tester.runAsync(() => c.read(sessionProvider.notifier).logout());
    await tester.pumpAndSettle();
    expect(c.read(chatDraftProvider).text, isEmpty);
  });

  for (final w in [320.0, 360.0, 412.0]) {
    testWidgets('${w.toInt()} dp teks 2,0 tanpa overflow', (tester) async {
      await _pumpApp(tester, w: w, h: 640, scale: 2);
      await tester.scrollUntilVisible(
        find.byKey(NavKeys.homeContinue),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
