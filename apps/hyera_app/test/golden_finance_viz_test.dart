// Golden visual Finance app-v0.4.2 (V3 donat, V6 Home satu kolom/Mode contoh).
// Data sintetis, font uji Ahem. Regenerasi hanya untuk perubahan visual yang
// disengaja: flutter test test/golden_finance_viz_test.dart --update-goldens
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';

import 'finance/finance_harness.dart';
import 'finance/viz_fixtures.dart';

Future<void> _expect(String name) =>
    expectLater(find.byType(HyeraApp), matchesGoldenFile('goldens/$name.png'));

Future<void> _openDetail(WidgetTester tester) async {
  final detail = find.text('Lihat detail ›');
  await tester.ensureVisible(detail.first);
  await tester.pumpAndSettle();
  await tester.tap(detail.first);
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester) async {
  // Ikon kartu aktif: paling kanan di dalam viewport.
  final eyes = find.byTooltip('Tampilkan angka');
  var best = eyes.first;
  var dx = double.negativeInfinity;
  for (var i = 0; i < eyes.evaluate().length; i++) {
    final c = tester.getCenter(eyes.at(i));
    if (c.dx < tester.view.physicalSize.width && c.dx > dx) {
      best = eyes.at(i);
      dx = c.dx;
    }
  }
  await tester.ensureVisible(best);
  await tester.pumpAndSettle();
  await tester.tap(best);
  await tester.pumpAndSettle();
}

void main() {
  for (final b in Brightness.values) {
    final t = b.name;

    testWidgets('golden S08b Total donat tersamar $t', (tester) async {
      await pumpFinance(
        tester,
        repo: portfolioRepo(okPortfolio()),
        brightness: b,
        size: const Size(400, 1500),
      );
      await _openDetail(tester);
      await _expect('finance_s08b_donut_hidden_$t');
    });

    testWidgets('golden S08b Total donat terlihat $t', (tester) async {
      await pumpFinance(
        tester,
        repo: portfolioRepo(okPortfolio()),
        brightness: b,
        size: const Size(400, 1500),
      );
      await _openDetail(tester);
      await _reveal(tester);
      await _expect('finance_s08b_donut_visible_$t');
    });
  }

  testWidgets('golden S08b Total donat 360 dp teks 200% (terang)', (
    tester,
  ) async {
    await pumpFinance(
      tester,
      repo: portfolioRepo(okPortfolio()),
      size: const Size(360, 2400),
      textScale: 2,
    );
    await _openDetail(tester);
    await _reveal(tester);
    await _expect('finance_s08b_donut_360_text200_light');
  });

  testWidgets(
    'golden Home kartu Keuangan satu kolom 360 dp teks 200% terlihat',
    (tester) async {
      await pumpFinanceBackend(
        tester,
        defaultRepo(),
        size: const Size(360, 3400),
        textScale: 2,
      );
      await tester.ensureVisible(find.byTooltip('Tampilkan angka'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tampilkan angka'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Selisih bulan ini'));
      await tester.pumpAndSettle();
      await _expect('home_finance_visible_360_light_x2_card');
    },
  );

  testWidgets('golden Home kartu Keuangan Mode contoh 411 dp (terang)', (
    tester,
  ) async {
    await pumpFinanceBackend(
      tester,
      sampleFixtureRepo(),
      sample: true,
      size: const Size(411, 2000),
    );
    await tester.ensureVisible(find.byTooltip('Tampilkan angka'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tampilkan angka'));
    await tester.pumpAndSettle();
    await _expect('home_finance_sample_411_light');
  });
}
