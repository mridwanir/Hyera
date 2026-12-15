// app-v0.3.0 S2: lima tujuan, Back (tabel navigation-specifications §Aurora),
// asal Chat, dan flag rollback. Data sintetis.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/app/router.dart';
import 'package:hyera_app/core/config/aurora_flag.dart';
import 'package:hyera_app/core/widgets/app_shell.dart';
import 'package:hyera_app/core/widgets/aurora_shell.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/overview/presentation/more_screen.dart';

import 'helpers/navigation.dart';
import 'helpers/test_overrides.dart';

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  bool aurora = true,
}) async {
  final backend = TestBackend();
  await tester.runAsync(backend.signIn);
  final container = ProviderContainer(
    overrides: [
      ...backend.overrides,
      auroraShellProvider.overrideWithValue(aurora),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Catatan `SystemNavigator`: App keluar dan siapa yang menangani back.
(List<String>, List<bool>) _recordSystem(WidgetTester tester) {
  final pops = <String>[];
  final handles = <bool>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'SystemNavigator.pop') pops.add(call.method);
      if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
        handles.add(call.arguments as bool);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return (pops, handles);
}

String _location(ProviderContainer c) =>
    c.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

const _roots = [
  (NavKeys.planner, AppRoutes.planner),
  (NavKeys.activity, AppRoutes.activity),
  (NavKeys.more, AppRoutes.more),
];

void main() {
  for (final (key, path) in _roots) {
    testWidgets('Back di $path → Home; App tidak keluar', (tester) async {
      final (pops, handles) = _recordSystem(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final c = await _pumpApp(tester);
      await _tap(tester, key);
      expect(_location(c), path);
      expect(handles.last, isTrue, reason: 'predictive back ditangani App');

      await _back(tester);
      expect(_location(c), AppRoutes.home);
      expect(pops, isEmpty);
      expect(handles.last, isFalse);
    });

    testWidgets('Chat dari $path: tanpa tombol Kembali, Back sistem ke asal', (
      tester,
    ) async {
      final c = await _pumpApp(tester);
      await _tap(tester, key);
      await _tap(tester, NavKeys.chat);
      expect(_location(c), AppRoutes.chat);
      expect(find.byType(HyeraNavBar), findsNothing);
      expect(find.byKey(NavKeys.back), findsNothing);
      expect(find.byTooltip('Kembali'), findsNothing);
      expect(find.byType(BackButton), findsNothing);
      // Menu di kiri header.
      expect(
        tester.getCenter(find.byKey(NavKeys.menu)).dx,
        lessThan(tester.getCenter(find.byType(AppBar)).dx / 2),
      );
      expect(find.byTooltip('Buka menu'), findsOneWidget);
      await _back(tester);
      expect(_location(c), path);
    });
  }

  testWidgets('deep link Chat tanpa asal → Home', (tester) async {
    final c = await _pumpApp(tester);
    c.read(routerProvider).go(AppRoutes.chat);
    await tester.pumpAndSettle();
    await _back(tester);
    expect(_location(c), AppRoutes.home);
  });

  testWidgets('Pengaturan: layar detail tanpa nav, Back → More → Home; '
      'back tetap ditangani App', (tester) async {
    final (pops, handles) = _recordSystem(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final c = await _pumpApp(tester);
    await goTo(tester, NavTarget.settings);
    expect(find.text('Tema'), findsOneWidget);
    expect(find.byType(HyeraNavBar), findsNothing);
    expect(handles.last, isTrue);

    await _back(tester);
    expect(find.byType(MoreScreen), findsOneWidget);
    expect(find.byType(HyeraNavBar), findsOneWidget);
    expect(handles.last, isTrue);

    await _back(tester);
    expect(_location(c), AppRoutes.home);
    expect(handles.last, isFalse);
    expect(pops, isEmpty);
  });

  testWidgets('tombol tengah: ≥ 64 dp, "HYERA, buka Chat", tidak terpilih', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pumpApp(tester);
    expect(
      tester.getSize(find.byKey(NavKeys.chat)).width,
      greaterThanOrEqualTo(64),
    );
    expect(
      tester.getSemantics(find.byKey(NavKeys.chat)),
      isSemantics(label: 'HYERA, buka Chat', isButton: true),
    );
    handle.dispose();
  });

  for (final scale in [1.3, 2.0]) {
    testWidgets('320 dp teks $scale: lima label utuh, sasaran ≥ 48', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await _pumpApp(tester);
      for (final key in [
        NavKeys.home,
        NavKeys.planner,
        NavKeys.chat,
        NavKeys.activity,
        NavKeys.more,
      ]) {
        final size = tester.getSize(find.byKey(key));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('layar lebar: rail lima tujuan; detail di samping rail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpApp(tester);
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.destinations.length, 5);
    await _tap(tester, NavKeys.chat);
    expect(find.byKey(NavKeys.back), findsNothing);
    await _tap(tester, NavKeys.more);
    await _tap(tester, NavKeys.settings);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Tema'), findsOneWidget);
  });

  testWidgets('flag mati: shell lama tiga tujuan, ← Chat ke Beranda', (
    tester,
  ) async {
    final c = await _pumpApp(tester, aurora: false);
    expect(find.byType(SanctuaryNavBar), findsOneWidget);
    expect(find.byType(HyeraNavBar), findsNothing);
    await _tap(tester, NavKeys.settings);
    expect(find.byKey(NavKeys.back), findsNothing);
    await _tap(tester, NavKeys.chat);
    expect(find.byTooltip(chatBackToHomeLabel), findsOneWidget);
    await _back(tester);
    expect(_location(c), AppRoutes.home);
  });
}
