// Golden S08 Finance dan S08b Detail Portofolio (app-v0.4.0). Data sintetis
// (fixture DEMO-*), font Ahem bawaan test.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/api/api_failure.dart';

import 'finance/fake_finance_repository.dart';
import 'finance/finance_harness.dart';

const _size = Size(400, 1500);

Future<void> _expect(String name) =>
    expectLater(find.byType(HyeraApp), matchesGoldenFile('goldens/$name.png'));

/// Ketuk tab di SegmentedButton (label yang sama muncul juga di ringkasan).
Future<void> _tapTab(WidgetTester tester, String label) async {
  final f = find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is SegmentedButton,
      skipOffstage: false,
    ),
    matching: find.text(label, skipOffstage: false),
  );
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  // Kontrol privasi berupa ikon mata (label lewat tooltip).
  final f = text.endsWith(' angka') ? find.byTooltip(text) : find.text(text);
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

void main() {
  for (final b in Brightness.values) {
    final t = b.name;

    testWidgets('golden S08 tersamar $t', (tester) async {
      await pumpFinance(tester, brightness: b, size: _size);
      await _expect('finance_s08_hidden_$t');
    });

    testWidgets('golden S08 terlihat $t', (tester) async {
      await pumpFinance(tester, brightness: b, size: _size);
      await _tapText(tester, 'Tampilkan angka');
      await _expect('finance_s08_visible_$t');
    });
  }

  testWidgets('golden S08 gagal per bagian (terang)', (tester) async {
    final repo = defaultRepo()
      ..onSummary = (_, _) async =>
          throw ApiFailure.fromCode(ApiErrorCode.readUnavailable);
    await pumpFinance(tester, repo: repo, size: _size);
    await _expect('finance_s08_error_light');
  });

  testWidgets('golden S08 Kurangi efek (gelap, terlihat)', (tester) async {
    await pumpFinance(
      tester,
      brightness: Brightness.dark,
      size: _size,
      reduceEffects: true,
    );
    await _tapText(tester, 'Tampilkan angka');
    await _expect('finance_s08_reduced_dark');
  });

  testWidgets('golden S08 teks 200% (terang, terlihat)', (tester) async {
    await pumpFinance(tester, size: const Size(360, 1500), textScale: 2);
    await _tapText(tester, 'Tampilkan angka');
    await _expect('finance_s08_text200_light');
  });

  // --- S08b --------------------------------------------------------------

  Future<void> openDetail(WidgetTester tester) async {
    await _tapText(tester, 'Lihat detail ›');
  }

  for (final b in Brightness.values) {
    final t = b.name;

    testWidgets('golden S08b Saham tersamar $t', (tester) async {
      await pumpFinance(
        tester,
        repo: sampleFixtureRepo(),
        brightness: b,
        size: _size,
      );
      await openDetail(tester);
      await _tapTab(tester, 'Saham');
      await _expect('finance_s08b_stocks_hidden_$t');
    });

    testWidgets('golden S08b Saham terlihat $t', (tester) async {
      await pumpFinance(
        tester,
        repo: sampleFixtureRepo(),
        brightness: b,
        size: _size,
      );
      await openDetail(tester);
      await _tapTab(tester, 'Saham');
      await _tapText(tester, 'Tampilkan angka');
      await _expect('finance_s08b_stocks_visible_$t');
    });

    testWidgets('golden S08b Total terlihat $t', (tester) async {
      await pumpFinance(
        tester,
        repo: sampleFixtureRepo(),
        brightness: b,
        size: _size,
      );
      await openDetail(tester);
      await _tapText(tester, 'Tampilkan angka');
      await _expect('finance_s08b_total_visible_$t');
    });

    testWidgets('golden S08b Kripto terlihat $t', (tester) async {
      await pumpFinance(
        tester,
        repo: sampleFixtureRepo(),
        brightness: b,
        size: _size,
      );
      await openDetail(tester);
      await _tapText(tester, 'Tampilkan angka');
      await _tapTab(tester, 'Kripto');
      await _expect('finance_s08b_crypto_visible_$t');
    });
  }

  testWidgets('golden S08b Kripto tersamar (gelap)', (tester) async {
    await pumpFinance(
      tester,
      repo: sampleFixtureRepo(),
      brightness: Brightness.dark,
      size: _size,
    );
    await openDetail(tester);
    await _tapTab(tester, 'Kripto');
    await _expect('finance_s08b_crypto_hidden_dark');
  });

  testWidgets('golden S08b Dividen terlihat (terang)', (tester) async {
    await pumpFinance(tester, repo: sampleFixtureRepo(), size: _size);
    await openDetail(tester);
    await _tapText(tester, 'Tampilkan angka');
    await _tapTab(tester, 'Dividen');
    await _expect('finance_s08b_dividends_visible_light');
  });

  testWidgets('golden S08b Terealisasi terlihat (gelap)', (tester) async {
    await pumpFinance(
      tester,
      repo: sampleFixtureRepo(),
      brightness: Brightness.dark,
      size: _size,
    );
    await openDetail(tester);
    await _tapText(tester, 'Tampilkan angka');
    await _tapTab(tester, 'Terealisasi');
    await _expect('finance_s08b_realized_visible_dark');
  });

  testWidgets('golden S08b partial dari gateway (terang)', (tester) async {
    await pumpFinance(tester, size: _size); // fixture gateway: harga kosong
    await openDetail(tester);
    await _tapText(tester, 'Tampilkan angka');
    await _expect('finance_s08b_partial_light');
  });

  testWidgets('golden S08b gagal per bagian (terang)', (tester) async {
    final j = jsonFixture('v1_finance_portfolio_partial.json');
    final payload = j['payload']! as Map<String, Object?>;
    payload['dividends'] = null;
    payload['realized'] = null;
    payload['coverage'] = {'total_positions': 3, 'valued_positions': 3};
    final repo = defaultRepo()
      ..onPortfolio = (_) async => portfolioEnvelope({
        ...j,
        'partial_reasons': [
          'section_failed:dividends',
          'section_failed:realized',
        ],
      });
    await pumpFinance(tester, repo: repo, size: _size);
    await openDetail(tester);
    await _tapTab(tester, 'Dividen');
    await _expect('finance_s08b_section_failed_light');
  });

  testWidgets('golden S08b Mode contoh (terang, terlihat)', (tester) async {
    await pumpFinance(tester, sample: true, size: _size);
    await _tapText(tester, 'Lihat detail portofolio contoh');
    await _tapText(tester, 'Tampilkan angka');
    await _expect('finance_s08b_sample_mode_light');
  });

  testWidgets('golden S08 kartu Portofolio fixture §9 (terang, terlihat)', (
    tester,
  ) async {
    await pumpFinance(tester, repo: sampleFixtureRepo(), size: _size);
    await _tapText(tester, 'Tampilkan angka');
    await _expect('finance_s08_portfolio_card_light');
  });

  testWidgets('golden S08b teks 200% (terang, terlihat)', (tester) async {
    await pumpFinance(
      tester,
      repo: sampleFixtureRepo(),
      size: const Size(360, 1500),
      textScale: 2,
    );
    await openDetail(tester);
    await _tapText(tester, 'Tampilkan angka');
    await _expect('finance_s08b_text200_light');
  });
}
