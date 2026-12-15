// app-v0.3.0 S7: Mode contoh (brief §4, VQA-75/76/77).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/app/router.dart';
import 'package:hyera_app/core/backend/repository_providers.dart';
import 'package:hyera_app/core/preferences/bool_preference.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/chat/presentation/chat_draft.dart';
import 'package:hyera_app/features/demo/sample_copy.dart';
import 'package:hyera_app/features/demo/sample_mode.dart';
import 'package:hyera_app/features/demo/sample_widgets.dart';
import 'package:hyera_app/features/home/presentation/home_screen.dart';
import 'package:hyera_app/features/overview/presentation/soon_card.dart';

import 'helpers/counting_repository.dart';
import 'helpers/navigation.dart';
import 'helpers/test_overrides.dart';

Future<(CountingRepository, ProviderContainer)> _pumpApp(
  WidgetTester tester, {
  BoolPreferenceStore? store,
  int hour = 9,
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
  final repo = CountingRepository(backend.repo);
  final container = ProviderContainer(
    overrides: [
      ...backend.overrides,
      hyeraRepositoryProvider.overrideWithValue(repo),
      homeClockProvider.overrideWithValue(() => DateTime(2026, 12, 7, hour)),
      boolPreferenceStoreProvider.overrideWithValue(
        store ?? InMemoryBoolPreferenceStore({sampleModeKey: true}),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  return (repo, container);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Ketuk semua kartu contoh di layar aktif.
Future<void> _tapAllSamples(WidgetTester tester) async {
  final cards = find.descendant(
    of: find.byType(SampleCard),
    matching: find.byType(InkWell),
  );
  final count = cards.evaluate().length;
  expect(count, greaterThan(0));
  for (var i = 0; i < count; i++) {
    await _tap(tester, cards.at(i));
    expect(find.text(SampleCopy.noAction), findsOneWidget);
  }
}

/// Spanduk ada, tiap kartu contoh berlabel "Contoh", tanpa "Segera hadir".
void _expectSample(WidgetTester tester) {
  expect(find.text(SampleCopy.banner), findsOneWidget);
  expect(find.byType(SoonCard), findsNothing);
  for (final card in find.byType(SampleCard).evaluate()) {
    expect(
      find.descendant(
        of: find.byWidget(card.widget),
        matching: find.byType(SampleTag),
      ),
      findsWidgets,
    );
  }
}

void main() {
  testWidgets('bawaan mati: tanpa spanduk atau data contoh', (tester) async {
    await _pumpApp(tester, store: InMemoryBoolPreferenceStore());
    expect(find.text(SampleCopy.banner), findsNothing);
    expect(find.byType(SampleCard), findsNothing);
    expect(find.byType(SoonCard), findsNWidgets(3));
  });

  testWidgets('semua layar terdampak: berlabel, tanpa aksi, tanpa panggilan', (
    tester,
  ) async {
    final (repo, c) = await _pumpApp(tester);
    final before = repo.calls.length;
    c.read(chatDraftProvider).text = 'draf asli';
    String location() =>
        c.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

    _expectSample(tester);
    await _tapAllSamples(tester);
    expect(location(), AppRoutes.home);

    await _tap(tester, find.byKey(NavKeys.planner));
    _expectSample(tester);
    await _tapAllSamples(tester);
    await _tap(tester, find.text('Mendatang'));
    expect(location(), AppRoutes.planner);

    await _tap(tester, find.byKey(NavKeys.activity));
    _expectSample(tester);
    await _tapAllSamples(tester);
    expect(location(), AppRoutes.activity);

    await _tap(tester, find.byKey(NavKeys.more));
    expect(find.text(SampleCopy.banner), findsOneWidget);
    expect(find.byType(SampleTag), findsNWidgets(4));
    for (final module in [
      'Finance',
      'Knowledge',
      'Goals & Projects',
      'Action History',
    ]) {
      await _tap(tester, find.text(module));
      _expectSample(tester);
      await _tapAllSamples(tester);
      await _tap(tester, find.byKey(NavKeys.back));
    }

    expect(repo.calls.length, before, reason: repo.calls.join(','));
    expect(c.read(chatDraftProvider).text, 'draf asli');
  });

  testWidgets('Chat tidak terpengaruh', (tester) async {
    await _pumpApp(tester);
    await goTo(tester, NavTarget.chat);
    expect(find.text(SampleCopy.banner), findsNothing);
    expect(find.text(SampleCopy.tag), findsNothing);
    expect(find.textContaining('Contoh'), findsNothing);
  });

  testWidgets('"Matikan" di spanduk menghapus semua contoh dan tersimpan', (
    tester,
  ) async {
    final store = InMemoryBoolPreferenceStore({sampleModeKey: true});
    await _pumpApp(tester, store: store);
    await _tap(tester, find.text(SampleCopy.off));
    expect(find.byType(SampleCard), findsNothing);
    expect(find.text(SampleCopy.banner), findsNothing);
    expect(await store.read(sampleModeKey), isFalse);
  });

  testWidgets('sakelar Pengaturan menyalakan dan menyimpan', (tester) async {
    final store = InMemoryBoolPreferenceStore();
    await _pumpApp(tester, store: store);
    await goTo(tester, NavTarget.settings);
    await _tap(tester, find.text(SampleCopy.toggle));
    expect(await store.read(sampleModeKey), isTrue);
    await goTo(tester, NavTarget.home);
    expect(find.text(SampleCopy.banner), findsOneWidget);
  });

  for (final (hour, state) in [
    (6, SampleHomeState.morning),
    (13, SampleHomeState.working),
    (19, SampleHomeState.evening),
    (23, SampleHomeState.resting),
  ]) {
    testWidgets('Home ${state.name} mengikuti ritme', (tester) async {
      await _pumpApp(tester, hour: hour);
      expect(find.text(state.title), findsOneWidget);
      expect(find.text(state.subtitle), findsOneWidget);
    });
  }

  testWidgets('"Contoh" dibaca sebelum isi', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpApp(tester);
    expect(
      tester
          .getSemantics(find.text(SampleHomeState.morning.title))
          .label
          .startsWith(SampleCopy.tag),
      isTrue,
    );
    handle.dispose();
  });

  testWidgets('320 dp teks 2,0 tanpa overflow', (tester) async {
    await _pumpApp(tester, w: 320, h: 700, scale: 2);
    for (final key in [NavKeys.planner, NavKeys.activity, NavKeys.more]) {
      await _tap(tester, find.byKey(key));
      await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$key');
    }
  });

  test('data layer tidak mengimpor demo; demo tidak menyentuh data', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      final path = file.path.replaceAll(r'\', '/');
      final imports = file
          .readAsLinesSync()
          .where((l) => l.startsWith('import '))
          .join('\n');
      if (path.contains('/demo/')) {
        for (final banned in [
          'backend',
          'core/api',
          'core/session',
          'features/chat',
          '../chat',
          'go_router',
          'dio',
        ]) {
          expect(imports, isNot(contains(banned)), reason: path);
        }
      } else if (path.contains('/core/') || path.contains('/domain/')) {
        expect(imports, isNot(contains('/demo/')), reason: path);
      }
    }
  });
}
