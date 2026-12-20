// app-v0.4.0 F4: status privasi hanya di memori, reset lifecycle/sesi.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/session/session_controller.dart';
import 'package:hyera_app/features/finance/application/finance_privacy.dart';

import '../helpers/test_overrides.dart';

Future<ProviderContainer> _pump(WidgetTester tester) async {
  final backend = TestBackend();
  await tester.runAsync(backend.signIn);
  final container = ProviderContainer(overrides: backend.overrides);
  addTearDown(container.dispose);
  container.listen(sessionProvider, (_, _) {});
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const FinancePrivacyHost(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  expect(container.read(sessionProvider).status, SessionStatus.signedIn);
  return container;
}

void main() {
  testWidgets('bawaan tersamar pada sesi baru', (tester) async {
    final c = await _pump(tester);
    expect(c.read(financeHiddenProvider), isTrue);
  });

  testWidgets('tampilkan/sembunyikan mengikuti pilihan', (tester) async {
    final c = await _pump(tester);
    c.read(financeHiddenProvider.notifier).reveal();
    expect(c.read(financeHiddenProvider), isFalse);
    c.read(financeHiddenProvider.notifier).conceal();
    expect(c.read(financeHiddenProvider), isTrue);
    c.read(financeHiddenProvider.notifier).toggle();
    expect(c.read(financeHiddenProvider), isFalse);
  });

  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.detached,
  ]) {
    testWidgets('keluar foreground ($state) langsung tersamar', (tester) async {
      final c = await _pump(tester);
      c.read(financeHiddenProvider.notifier).reveal();
      tester.binding.handleAppLifecycleStateChanged(state);
      expect(c.read(financeHiddenProvider), isTrue);
    });
  }

  testWidgets('kembali aktif tidak menampilkan angka otomatis', (tester) async {
    final c = await _pump(tester);
    c.read(financeHiddenProvider.notifier).reveal();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(c.read(financeHiddenProvider), isTrue);
  });

  testWidgets('tetap tersamar di setiap langkah jalur kembali', (tester) async {
    final c = await _pump(tester);
    c.read(financeHiddenProvider.notifier).reveal();
    final seen = <bool>[];
    c.listen(financeHiddenProvider, (_, v) => seen.add(v));
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
      expect(c.read(financeHiddenProvider), isTrue, reason: '$s');
    }
    expect(seen.contains(false), isFalse);
  });

  testWidgets('logout / 401 / sesi berakhir menyamarkan lagi', (tester) async {
    final c = await _pump(tester);
    c.read(financeHiddenProvider.notifier).reveal();
    await tester.runAsync(c.read(sessionProvider.notifier).onUnauthorized);
    await tester.pump();
    expect(c.read(sessionProvider).status, SessionStatus.signedOut);
    expect(c.read(financeHiddenProvider), isTrue);
  });
}
