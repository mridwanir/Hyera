import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/theme/app_theme.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/home/presentation/home_screen.dart';
import 'package:hyera_app/features/pairing/presentation/qr_scanner_frame.dart';

import 'helpers/navigation.dart';
import 'helpers/test_overrides.dart';

Future<TestBackend> _pump(
  WidgetTester tester, {
  bool textChat = true,
  int hour = 9,
  bool signedIn = true,
}) async {
  final backend = TestBackend(textChat: textChat);
  if (signedIn) await tester.runAsync(backend.signIn);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...backend.overrides,
        homeClockProvider.overrideWithValue(() => DateTime(2026, 12, 7, hour)),
      ],
      child: const HyeraApp(),
    ),
  );
  await tester.pumpAndSettle();
  return backend;
}

void _size(WidgetTester tester, double w, double h) {
  tester.view.physicalSize = Size(w, h);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('Home', () {
    test('sapaan mengikuti jam lokal', () {
      expect(greetingForHour(4), 'Selamat pagi');
      expect(greetingForHour(10), 'Selamat pagi');
      expect(greetingForHour(11), 'Selamat siang');
      expect(greetingForHour(14), 'Selamat siang');
      expect(greetingForHour(15), 'Selamat sore');
      expect(greetingForHour(17), 'Selamat sore');
      expect(greetingForHour(18), 'Selamat malam');
      expect(greetingForHour(3), 'Selamat malam');
    });

    testWidgets('menampilkan sapaan + nama dari me + status nyata', (
      tester,
    ) async {
      _size(tester, 400, 1600);
      await _pump(tester, hour: 16);
      expect(find.text('Selamat sore, Owner Demo'), findsOneWidget);
      expect(find.text('Terhubung ke HYERA'), findsOneWidget);
    });

    testWidgets('text_chat true → "Lanjutkan di Chat" membawa draf tanpa '
        'kirim', (tester) async {
      _size(tester, 400, 1600);
      final backend = await _pump(tester);
      expect(find.text('Chat belum tersedia'), findsNothing);
      await tester.enterText(find.byType(TextField), 'draf dari Home');
      await tester.tap(find.byKey(NavKeys.homeContinue));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada pesan'), findsOneWidget);
      expect(find.text('draf dari Home'), findsOneWidget);
      expect(backend.repo.storedMessageCount, 0);
    });

    testWidgets('text_chat false → status + Telegram, tanpa composer/aksi', (
      tester,
    ) async {
      _size(tester, 400, 1600);
      await _pump(tester, textChat: false);
      expect(find.text('Chat belum tersedia'), findsOneWidget);
      expect(find.textContaining('Telegram'), findsOneWidget);
      expect(find.text('Tanya HYERA…'), findsNothing);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('tanpa fitur palsu: tidak ada insight/notifikasi/shortcut', (
      tester,
    ) async {
      _size(tester, 400, 900);
      await _pump(tester);
      expect(find.byIcon(Icons.notifications_outlined), findsNothing);
      expect(find.byIcon(Icons.mic), findsNothing);
      expect(find.byIcon(Icons.attach_file), findsNothing);
      // v2.0: kalimat tetap, bukan insight karangan.
      expect(find.textContaining('Satu hal'), findsOneWidget);
    });

    testWidgets('data contoh diberi label "Mode demo" di mock', (tester) async {
      _size(tester, 400, 1600);
      await _pump(tester);
      expect(find.text('Mode demo'), findsOneWidget);
    });

    testWidgets('info teknis tidak di Home (kontrak/perangkat)', (
      tester,
    ) async {
      _size(tester, 400, 900);
      await _pump(tester);
      expect(find.textContaining('Kontrak API'), findsNothing);
      expect(find.textContaining('HP Uji'), findsNothing);
    });

    for (final w in [320.0, 360.0, 430.0]) {
      testWidgets('lebar ${w.toInt()} dp, teks 2,0 tanpa overflow', (
        tester,
      ) async {
        _size(tester, w, 640);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pump(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Settings', () {
    testWidgets('grup Tampilan, Perangkat, Tentang dan sistem + Logout', (
      tester,
    ) async {
      _size(tester, 400, 1400);
      await _pump(tester);
      await goTo(tester, NavTarget.settings);
      await tester.pumpAndSettle();
      for (final t in ['Tampilan', 'Perangkat', 'Tentang dan sistem', 'Tema']) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
      expect(find.widgetWithText(OutlinedButton, 'Logout'), findsOneWidget);
      expect(find.text('Kontrak API'), findsOneWidget);
      expect(find.text('v1'), findsOneWidget);
    });

    for (final w in [320.0, 360.0, 430.0]) {
      testWidgets(
        'lebar ${w.toInt()} dp, teks 2,0 tanpa overflow (F-APP-DESIGN-01)',
        (tester) async {
          _size(tester, w, 640);
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await _pump(tester);
          await goTo(tester, NavTarget.settings);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.scrollUntilVisible(
            find.widgetWithText(OutlinedButton, 'Logout'),
            300,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Chat', () {
    testWidgets(
      'jawaban asisten: teks bersih tanpa bubble, user bubble tinted',
      (tester) async {
        _size(tester, 400, 900);
        await _pump(tester);
        await tester.tap(find.byKey(NavKeys.chat));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Halo');
        await tester.pump();
        await tester.tap(find.byTooltip('Kirim'));
        await tester.pumpAndSettle();
        expect(find.text('Halo'), findsOneWidget);
        final reply = find.textContaining('balasan demo');
        expect(reply, findsOneWidget);
        // Teks balasan tidak berada di dalam DecoratedBox berwarna (bubble).
        final bubble = find.ancestor(
          of: reply,
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).color != null,
          ),
        );
        expect(bubble, findsNothing);
        final user = find.ancestor(
          of: find.text('Halo'),
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).color != null,
          ),
        );
        expect(user, findsWidgets);
      },
    );

    testWidgets('judul menandai mode demo hanya di mock', (tester) async {
      _size(tester, 400, 900);
      await _pump(tester);
      await tester.tap(find.byKey(NavKeys.chat));
      await tester.pumpAndSettle();
      expect(find.text('HYERA (demo)'), findsOneWidget);
    });

    testWidgets('lebar 320 dp, teks 2,0, kirim pesan panjang tanpa overflow', (
      tester,
    ) async {
      _size(tester, 320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pump(tester);
      await tester.tap(find.byKey(NavKeys.chat));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'kata ' * 60);
      await tester.pump();
      await tester.tap(find.byTooltip('Kirim'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Pairing & QR', () {
    testWidgets('Pairing 320 dp teks 2,0 tanpa overflow', (tester) async {
      _size(tester, 320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pump(tester, signedIn: false);
      expect(find.text('Hubungkan HP'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Pairing di layar tinggi menampilkan persona', (tester) async {
      _size(tester, 400, 900);
      await _pump(tester, signedIn: false);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('QrScannerFrame: petunjuk + jalan keluar manual', (
      tester,
    ) async {
      var manual = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: QrScannerFrame(onManual: () => manual++)),
        ),
      );
      expect(find.text(QrScannerFrame.instruction), findsOneWidget);
      await tester.tap(find.text('Ketik kode manual'));
      expect(manual, 1);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  });

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('kontras teks Beranda/Chat/Pengaturan ${brightness.name}', (
      tester,
    ) async {
      _size(tester, 400, 900);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _pump(tester);
      for (final label in [
        NavTarget.chat,
        NavTarget.settings,
        NavTarget.home,
      ]) {
        await goTo(tester, label);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      }
    });
  }
}
