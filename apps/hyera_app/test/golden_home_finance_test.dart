// Golden kartu Keuangan di Home (app-v0.4.1). Data sintetis (fixture
// gateway), font uji Ahem. Regenerasi hanya untuk perubahan visual yang
// disengaja: flutter test test/golden_home_finance_test.dart --update-goldens
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/api/api_failure.dart';

import 'finance/fake_finance_repository.dart';
import 'finance/finance_harness.dart';
import 'home/home_finance_card_test.dart' show pumpHome;

Future<void> _expect(String name) =>
    expectLater(find.byType(HyeraApp), matchesGoldenFile('goldens/$name.png'));

FakeFinanceRepository _repo({
  bool portfolioOk = false,
  bool portfolioFails = false,
  bool summaryFails = false,
  bool empty = false,
}) {
  final r = defaultRepo();
  if (portfolioOk) {
    r.onPortfolio = (_) async => portfolioEnvelope({
      ...jsonFixture('v1_finance_portfolio_partial.json'),
      'status': 'ok',
      'freshness': 'fresh',
      'partial_reasons': <String>[],
    });
  }
  if (portfolioFails) {
    r.onPortfolio = (_) async =>
        throw ApiFailure.fromCode(ApiErrorCode.readUnavailable);
  }
  if (summaryFails) {
    r.onSummary = (_, _) async =>
        throw ApiFailure.fromCode(ApiErrorCode.readUnavailable);
  }
  if (empty) {
    r.onSummary = (_, _) async => summaryEnvelope({
      ...jsonFixture('v1_finance_summary_ok.json'),
      'status': 'empty',
    });
  }
  return r;
}

Future<void> _show(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Tampilkan angka'));
  await tester.pumpAndSettle();
}

void main() {
  // (nama, lebar, gelap?, skala teks)
  const views = [
    ('411_light', 411.0, Brightness.light, 1.0),
    ('360_dark', 360.0, Brightness.dark, 1.0),
    ('360_light_x2', 360.0, Brightness.light, 2.0),
  ];
  for (final (name, width, brightness, scale) in views) {
    final size = Size(width, scale > 1 ? 1700 : 1100);

    testWidgets('golden kartu Keuangan tersamar $name', (tester) async {
      await pumpHome(
        tester,
        brightness: brightness,
        size: size,
        textScale: scale,
      );
      await _expect('home_finance_hidden_$name');
    });

    testWidgets('golden kartu Keuangan terlihat $name', (tester) async {
      await pumpHome(
        tester,
        repo: _repo(portfolioOk: true),
        brightness: brightness,
        size: size,
        textScale: scale,
      );
      await _show(tester);
      await _expect('home_finance_visible_$name');
    });
  }

  testWidgets('golden kartu Keuangan parsial 411_light', (tester) async {
    await pumpHome(tester, size: const Size(411, 1100));
    await _show(tester);
    await _expect('home_finance_partial_411_light');
  });

  testWidgets('golden kartu Keuangan gagal sebagian 360_dark', (tester) async {
    await pumpHome(
      tester,
      repo: _repo(portfolioFails: true),
      brightness: Brightness.dark,
      size: const Size(360, 1100),
    );
    await _show(tester);
    await _expect('home_finance_failed_360_dark');
  });

  testWidgets('golden kartu Keuangan gagal total 411_light', (tester) async {
    await pumpHome(
      tester,
      repo: _repo(portfolioFails: true, summaryFails: true),
      size: const Size(411, 1100),
    );
    await _show(tester);
    await _expect('home_finance_failed_411_light');
  });

  testWidgets('golden kartu Keuangan kosong 411_light', (tester) async {
    await pumpHome(
      tester,
      repo: _repo(empty: true),
      size: const Size(411, 1100),
    );
    await _show(tester);
    await _expect('home_finance_empty_411_light');
  });
}
