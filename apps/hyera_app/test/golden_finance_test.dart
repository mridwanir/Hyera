// Golden S08 Finance dan S08b Detail Portofolio (app-v0.4.0). Data sintetis
// (fixture DEMO-*), font Ahem bawaan test.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/api/api_failure.dart';

import 'finance/finance_harness.dart';

const _size = Size(400, 1500);

Future<void> _expect(String name) =>
    expectLater(find.byType(HyeraApp), matchesGoldenFile('goldens/$name.png'));

Future<void> _tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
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
}
