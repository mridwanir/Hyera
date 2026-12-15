// Golden sintetis (VQA-24). Data: mock deterministik, jam tetap 09:00,
// tanpa data nyata. Font uji = Ahem (kotak), jadi golden hanya menjaga
// layout/warna/komposisi, bukan bentuk huruf. Jangan regenerasi untuk
// menyembunyikan regresi: ubah hanya bila perubahan visual disengaja
// (`flutter test --update-goldens test/golden_test.dart`).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/home/presentation/home_screen.dart';

import 'helpers/navigation.dart';
import 'helpers/test_overrides.dart';

Future<TestBackend> _pump(
  WidgetTester tester,
  Brightness brightness, {
  bool signedIn = true,
  MockScenario scenario = MockScenario.normal,
}) async {
  tester.view.physicalSize = const Size(720, 1560);
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });
  final backend = TestBackend();
  backend.scenario = scenario;
  if (signedIn) await tester.runAsync(backend.signIn);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...backend.overrides,
        homeClockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 9)),
      ],
      child: const HyeraApp(),
    ),
  );
  await tester.pumpAndSettle();
  await _settleImages(tester);
  return backend;
}

/// Beri waktu nyata agar PNG persona selesai didecode sebelum difoto.
Future<void> _settleImages(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 400)),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  for (final b in Brightness.values) {
    final t = b.name;

    testWidgets('golden Home $t', (tester) async {
      await _pump(tester, b);
      await expectLater(
        find.byType(HyeraApp),
        matchesGoldenFile('goldens/home_$t.png'),
      );
    });

    testWidgets('golden Chat $t', (tester) async {
      await _pump(tester, b);
      await tester.tap(find.byKey(NavKeys.chat));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Tampilkan task hari ini');
      await tester.pump();
      await tester.tap(find.byTooltip('Kirim'));
      await tester.pumpAndSettle();
      await _settleImages(tester);
      await expectLater(
        find.byType(HyeraApp),
        matchesGoldenFile('goldens/chat_$t.png'),
      );
    });

    testWidgets('golden Pengaturan $t', (tester) async {
      await _pump(tester, b);
      await goTo(tester, NavTarget.settings);
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(HyeraApp),
        matchesGoldenFile('goldens/settings_$t.png'),
      );
    });

    testWidgets('golden Pairing $t', (tester) async {
      await _pump(tester, b, signedIn: false);
      await expectLater(
        find.byType(HyeraApp),
        matchesGoldenFile('goldens/pairing_$t.png'),
      );
    });

    testWidgets('golden state error $t', (tester) async {
      await _pump(tester, b, scenario: MockScenario.malformedResponse);
      // Kartu status ada di bawah kartu "Segera hadir" dan kotak tulis.
      await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
      await tester.pumpAndSettle();
      await _settleImages(tester);
      expect(find.text('Status layanan belum bisa dimuat.'), findsOneWidget);
      await expectLater(
        find.byType(HyeraApp),
        matchesGoldenFile('goldens/error_$t.png'),
      );
    });
  }
}
