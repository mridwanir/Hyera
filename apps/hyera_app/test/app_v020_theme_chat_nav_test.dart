// app-v0.2.0 Fase 3: D5 tema tersimpan di HP (R6/R7) dan R8 Chat layar
// penuh di HP. Data sintetis saja; penyimpanan aman memakai mock in-memory.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/api/token_store.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/session/session_controller.dart';
import 'package:hyera_app/core/theme/theme_mode_provider.dart';
import 'package:hyera_app/core/widgets/aurora_shell.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';
import 'package:hyera_app/features/chat/presentation/message_actions.dart';
import 'package:hyera_app/features/settings/presentation/settings_screen.dart';

import 'helpers/navigation.dart';
import 'helpers/test_overrides.dart';

/// Membaca gagal (mis. Keystore rusak).
class _BrokenReadStore implements ThemePreferenceStore {
  @override
  Future<ThemeMode?> read() async => throw StateError('read failed');
  @override
  Future<void> write(ThemeMode mode) async {}
  @override
  bool get holdsFirstFrame => false;
}

/// Membaca lambat: dikendalikan test.
class _SlowReadStore implements ThemePreferenceStore {
  final completer = Completer<ThemeMode?>();
  @override
  Future<ThemeMode?> read() => completer.future;
  @override
  Future<void> write(ThemeMode mode) async {}
  @override
  bool get holdsFirstFrame => false;
}

Future<(TestBackend, ProviderContainer)> _pumpApp(
  WidgetTester tester, {
  ThemePreferenceStore? store,
  TestBackend? backend,
  PollPolicy? policy,
}) async {
  final b =
      backend ??
      TestBackend(
        now: () => DateTime.utc(2026, 12, 9, 10),
        policy:
            policy ??
            const PollPolicy(
              initialDelay: Duration.zero,
              maxDelay: Duration.zero,
            ),
      );
  if (backend == null) await tester.runAsync(b.signIn);
  final container = ProviderContainer(
    overrides: [
      ...b.overrides,
      themePreferenceStoreProvider.overrideWithValue(
        store ?? InMemoryThemePreferenceStore(),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  return (b, container);
}

ThemeMode _themeMode(WidgetTester tester) =>
    tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;

/// Mencatat `SystemNavigator.pop` (App keluar) tanpa platform sungguhan.
List<String> _recordSystemPops(WidgetTester tester) {
  final pops = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'SystemNavigator.pop') pops.add(call.method);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return pops;
}

/// Nilai terakhir `SystemNavigator.setFrameworkHandlesBack` (predictive back
/// Android 13+/16): `false` → back ditangani sistem → App keluar.
List<bool> _recordFrameworkHandlesBack(WidgetTester tester) {
  final values = <bool>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
        values.add(call.arguments as bool);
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
  return values;
}

void main() {
  group('D5: tema tersimpan', () {
    testWidgets('tema tersimpan Gelap dipakai saat App dibuka', (tester) async {
      await _pumpApp(
        tester,
        store: InMemoryThemePreferenceStore(initial: ThemeMode.dark),
      );
      expect(_themeMode(tester), ThemeMode.dark);
    });

    testWidgets('pilihan disimpan dan tetap ada setelah Keluar', (
      tester,
    ) async {
      final store = InMemoryThemePreferenceStore();
      final (backend, container) = await _pumpApp(tester, store: store);
      await goTo(tester, NavTarget.settings);
      expect(find.text(themeSavedHint), findsOneWidget);
      await tester.tap(find.text('Gelap'));
      await tester.pumpAndSettle();
      expect(_themeMode(tester), ThemeMode.dark);
      expect(await store.read(), ThemeMode.dark);

      await tester.runAsync(
        () => container.read(sessionProvider.notifier).logout(),
      );
      await tester.pumpAndSettle();
      expect(await backend.tokens.readAccessToken(), isNull);
      expect(await store.read(), ThemeMode.dark);

      // App dibuka ulang (container baru) dengan penyimpanan yang sama.
      await tester.pumpWidget(const SizedBox());
      await _pumpApp(tester, store: store);
      expect(_themeMode(tester), ThemeMode.dark);
    });

    testWidgets('gagal simpan → tema tetap dipakai + catatan; hilang setelah '
        'simpan berikutnya berhasil', (tester) async {
      final store = InMemoryThemePreferenceStore(failWrites: true);
      await _pumpApp(tester, store: store);
      await goTo(tester, NavTarget.settings);
      expect(find.text(themeSaveFailedText), findsNothing);

      await tester.tap(find.text('Gelap'));
      await tester.pumpAndSettle();
      expect(_themeMode(tester), ThemeMode.dark);
      expect(find.text(themeSaveFailedText), findsOneWidget);
      expect(await store.read(), isNull);

      store.failWrites = false;
      await tester.tap(find.text('Terang'));
      await tester.pumpAndSettle();
      expect(_themeMode(tester), ThemeMode.light);
      expect(find.text(themeSaveFailedText), findsNothing);
      expect(await store.read(), ThemeMode.light);
    });

    testWidgets('gagal membaca → Sistem tanpa pesan', (tester) async {
      await _pumpApp(tester, store: _BrokenReadStore());
      expect(_themeMode(tester), ThemeMode.system);
      await goTo(tester, NavTarget.settings);
      expect(find.text(themeSaveFailedText), findsNothing);
    });

    test(
      'pilihan pengguna tidak ditimpa nilai tersimpan yang terlambat',
      () async {
        final store = _SlowReadStore();
        final c = ProviderContainer(
          overrides: [themePreferenceStoreProvider.overrideWithValue(store)],
        );
        addTearDown(c.dispose);
        expect(c.read(themeModeProvider), ThemeMode.system);
        c.read(themeModeProvider.notifier).set(ThemeMode.light);
        store.completer.complete(ThemeMode.dark);
        await Future<void>.delayed(Duration.zero);
        expect(c.read(themeModeProvider), ThemeMode.light);
      },
    );

    test(
      'Keystore: kunci tema terpisah; logout hanya menghapus token',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        final theme = SecureThemePreferenceStore();
        final tokens = SecureTokenStore();
        expect(await theme.read(), isNull);
        await theme.write(ThemeMode.dark);
        await tokens.writeAccessToken('token-sintetis');
        await tokens.clear();
        expect(await tokens.readAccessToken(), isNull);
        expect(await theme.read(), ThemeMode.dark);
        expect(SecureThemePreferenceStore.key, isNot(contains('token')));
      },
    );

    test('nilai tersimpan tidak dikenal → dianggap kosong', () async {
      FlutterSecureStorage.setMockInitialValues({
        SecureThemePreferenceStore.key: 'ungu',
      });
      expect(await SecureThemePreferenceStore().read(), isNull);
    });
  });

  group('R8 + Aurora: Chat layar penuh di HP', () {
    testWidgets('HP: tanpa kapsul dan tanpa ← di Chat, Back ke Beranda', (
      tester,
    ) async {
      await _pumpApp(tester);
      expect(find.byKey(NavKeys.back), findsNothing);
      await tester.tap(find.byKey(NavKeys.chat));
      await tester.pumpAndSettle();
      expect(find.byType(HyeraNavBar), findsNothing);
      expect(find.byKey(NavKeys.back), findsNothing);
      final menu = find.byKey(NavKeys.menu);
      expect(tester.getSize(menu).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(menu).width, greaterThanOrEqualTo(48));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.textContaining('Selamat '), findsOneWidget);
      expect(find.byType(HyeraNavBar), findsOneWidget);
    });

    for (final entry in ['kapsul navigasi', 'Tanya HYERA']) {
      testWidgets('masuk Chat lewat $entry sejak App dibuka: back ditangani '
          'App (bukan keluar), kembali ke Beranda → sistem lagi', (
        tester,
      ) async {
        final handles = _recordFrameworkHandlesBack(tester);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await _pumpApp(tester);
        handles.clear();
        if (entry == 'Tanya HYERA') {
          await tester.scrollUntilVisible(
            find.byKey(NavKeys.homeContinue),
            200,
          );
          await tester.pumpAndSettle();
        }
        await tester.tap(
          entry == 'Tanya HYERA'
              ? find.byKey(NavKeys.homeContinue)
              : find.byKey(NavKeys.chat),
        );
        await tester.pumpAndSettle();
        expect(handles, isNotEmpty);
        expect(handles.last, isTrue);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(handles.last, isFalse);
      });
    }

    testWidgets('back Android di Chat → Beranda, App tidak keluar', (
      tester,
    ) async {
      final pops = _recordSystemPops(tester);
      await _pumpApp(tester);
      await tester.tap(find.byKey(NavKeys.chat));
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.textContaining('Selamat '), findsOneWidget);
      expect(find.byType(HyeraNavBar), findsOneWidget);
      expect(pops, isEmpty);
    });

    testWidgets('lembar menu terbuka: back menutup lembar dulu', (
      tester,
    ) async {
      await _pumpApp(tester);
      await tester.tap(find.byKey(NavKeys.chat));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Halo');
      await tester.pump();
      await tester.tap(find.byTooltip('Kirim'));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Halo'));
      await tester.pumpAndSettle();
      expect(find.text(MessageActionCopy.copy), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(MessageActionCopy.copy), findsNothing);
      // Masih di Chat.
      expect(find.byKey(NavKeys.menu), findsOneWidget);
      expect(find.byType(HyeraNavBar), findsNothing);
    });

    testWidgets('draf dan job berjalan tetap ada setelah keluar-masuk Chat', (
      tester,
    ) async {
      final (backend, _) = await _pumpApp(
        tester,
        policy: const PollPolicy(maxAttempts: 50),
      );
      await tester.tap(find.byKey(NavKeys.chat));
      await tester.pumpAndSettle();
      backend.scenario = MockScenario.slowJob;
      await tester.enterText(find.byType(TextField), 'Pesan berjalan');
      await tester.pump();
      await tester.tap(find.byTooltip('Kirim'));
      await tester.pump(const Duration(seconds: 3));
      await tester.enterText(find.byType(TextField), 'draf belum dikirim');
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Selamat '), findsOneWidget);
      await tester.tap(find.byKey(NavKeys.chat));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Pesan berjalan'), findsOneWidget);
      expect(find.text('draf belum dikirim'), findsOneWidget);
      expect(find.text('Hentikan'), findsOneWidget);
      await tester.pump(const Duration(seconds: 205));
      await tester.pumpAndSettle();
    });

    testWidgets('layar lebar (≥ 840): rail tetap, tanpa ←', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pumpApp(tester);
      await tester.tap(find.byKey(NavKeys.chat));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byKey(NavKeys.back), findsNothing);
    });
  });
}
