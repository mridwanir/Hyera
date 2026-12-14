// Golden sintetis chat app-v0.1.4 (VQA-24): riwayat, konfirmasi aktif,
// konfirmasi kedaluwarsa, hasil tidak pasti. Jam tetap, data mock sintetis,
// font uji Ahem. Regenerasi hanya untuk perubahan visual yang disengaja:
// `flutter test --update-goldens test/golden_chat_v014_test.dart`.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/home/presentation/home_screen.dart';

import 'helpers/test_overrides.dart';

Future<void> _open(
  WidgetTester tester,
  Brightness brightness,
  MockScenario scenario, {
  String? send,
}) async {
  tester.view.physicalSize = const Size(720, 1560);
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    tester.view.reset();
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });
  final backend = TestBackend(now: () => DateTime.utc(2026, 12, 7, 10));
  backend.scenario = scenario;
  await tester.runAsync(backend.signIn);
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
  await tester.tap(find.byKey(NavKeys.chat));
  await tester.pumpAndSettle();
  if (send != null) {
    await tester.enterText(find.byType(TextField), send);
    await tester.pump();
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();
  }
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 400)),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  for (final b in Brightness.values) {
    final t = b.name;
    final cases = <(String, MockScenario, String?)>[
      ('chat_history', MockScenario.longHistory, null),
      (
        'chat_confirmation',
        MockScenario.needsConfirmation,
        'catat pengeluaran contoh',
      ),
      (
        'chat_confirmation_expired',
        MockScenario.confirmationExpired,
        'catat pengeluaran contoh',
      ),
      ('chat_outcome_unknown', MockScenario.jobTimeout, 'catat sesuatu'),
    ];
    for (final (name, scenario, send) in cases) {
      testWidgets('golden $name $t', (tester) async {
        await _open(tester, b, scenario, send: send);
        await expectLater(
          find.byType(HyeraApp),
          matchesGoldenFile('goldens/${name}_$t.png'),
        );
      });
    }
  }
}
