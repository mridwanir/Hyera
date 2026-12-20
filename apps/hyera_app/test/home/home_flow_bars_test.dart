// app-v0.4.2 V6: mini-batang Masuk/Keluar di kartu Keuangan Home.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/theme/app_tokens.dart';
import 'package:hyera_app/features/finance/domain/finance_models.dart';
import 'package:hyera_app/features/finance/presentation/finance_screen.dart';
import 'package:hyera_app/features/finance/presentation/visual_scale.dart';

import '../finance/fake_finance_repository.dart';
import '../finance/finance_harness.dart';

Finder get _eye => find.byTooltip('Tampilkan angka');

List<RatioBar> _bars(WidgetTester tester) => tester
    .widgetList<RatioBar>(find.byType(RatioBar, skipOffstage: false))
    .toList();

Future<void> _reveal(WidgetTester tester) async {
  await tester.ensureVisible(_eye);
  await tester.pumpAndSettle();
  await tester.tap(_eye);
  await tester.pumpAndSettle();
}

FakeFinanceRepository _repoWith(String income, String expense) {
  final j = jsonFixture('v1_finance_summary_ok.json');
  final payload = Map<String, Object?>.from(j['payload']! as Map);
  Map<String, Object?> money(String a) => {
    'amount': a,
    'currency': 'IDR',
    'scale': 0,
  };
  payload['income'] = money(income);
  payload['expense'] = money(expense);
  j['payload'] = payload;
  final r = defaultRepo();
  r.onSummary = (_, _) async => summaryEnvelope(j);
  return r;
}

void main() {
  group('setengah lebar (411 dp)', () {
    testWidgets('tersamar bawaan: dua mini-batang netral, tanpa request', (
      tester,
    ) async {
      final p = await pumpFinanceBackend(tester, defaultRepo());
      final bars = _bars(tester);
      expect(bars, hasLength(2));
      expect(bars.every((b) => b.ratio == null && b.color == null), isTrue);
      expect(bars.every((b) => b.size == BarSize.mini), isTrue);
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('Keluar'), findsOneWidget);
      expect(p.repo.calls, isEmpty);
    });

    testWidgets('ketuk mata: batang proporsional, tanpa nominal, 2 request', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final p = await pumpFinanceBackend(tester, defaultRepo());
      await _reveal(tester);
      final bars = _bars(tester);
      expect(bars, hasLength(2));
      expect(bars[0].ratio!.valueForTest, 1.0);
      expect(bars[1].ratio!.valueForTest, lessThan(0.001));
      expect(bars[0].color, SanctuaryPalette.light.primary);
      expect(bars[1].color, SanctuaryPalette.light.chartSecondary);
      // Kartu setengah lebar: tanpa nominal pemasukan/pengeluaran.
      expect(find.textContaining('7.391.846.520'), findsNothing);
      expect(find.textContaining('2.150.000'), findsNothing);
      // TalkBack tetap membacakan nominal server saat terlihat.
      expect(find.bySemanticsLabel('Masuk: Rp 7.391.846.520'), findsOneWidget);
      expect(find.bySemanticsLabel('Keluar: Rp 2.150.000'), findsOneWidget);
      // Tanpa request tambahan dibanding app-v0.4.1.
      expect(p.repo.calls, ['summary:this_month:c', 'pf:c']);
      handle.dispose();
    });

    testWidgets('semantik tersamar: "<label>, nilai disembunyikan"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpFinanceBackend(tester, defaultRepo());
      expect(
        find.bySemanticsLabel('Masuk: Nilai disembunyikan'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Keluar: Nilai disembunyikan'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('menyamarkan lagi: satu frame netral; pindah tab → tersamar', (
      tester,
    ) async {
      await pumpFinanceBackend(tester, defaultRepo());
      await _reveal(tester);
      expect(_bars(tester).every((b) => b.ratio != null), isTrue);
      await tester.tap(find.byTooltip('Sembunyikan angka'));
      await tester.pump();
      expect(_bars(tester).every((b) => b.ratio == null), isTrue);
    });

    testWidgets('ketuk mata tidak menavigasi; ketuk kartu membuka Finance', (
      tester,
    ) async {
      await pumpFinanceBackend(tester, defaultRepo());
      await _reveal(tester);
      expect(find.byType(FinanceScreen), findsNothing);
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.byType(FinanceScreen), findsOneWidget);
    });

    testWidgets('respons terlambat setelah disamarkan tidak membuka batang', (
      tester,
    ) async {
      final summary = Completer<ReadEnvelope<SummaryPayload>>();
      final repo = defaultRepo()..onSummary = (_, _) => summary.future;
      await pumpFinanceBackend(tester, repo);
      await tester.tap(_eye);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byTooltip('Sembunyikan angka'));
      await tester.pump();
      summary.complete(summaryEnvelope());
      await tester.pumpAndSettle();
      expect(_bars(tester).every((b) => b.ratio == null), isTrue);
      expect(find.textContaining('7.389.696.520'), findsNothing);
    });

    testWidgets('nilai negatif → tanpa batang (bukan nol)', (tester) async {
      await pumpFinanceBackend(tester, _repoWith('1000', '-5'));
      await _reveal(tester);
      expect(find.byType(RatioBar, skipOffstage: false), findsNothing);
      expect(find.text('Masuk'), findsNothing);
    });

    testWidgets('semua nol: track kosong, tanpa NaN', (tester) async {
      await pumpFinanceBackend(tester, _repoWith('0', '0'));
      await _reveal(tester);
      final bars = _bars(tester);
      expect(bars.map((b) => b.ratio!.valueForTest), everyElement(0.0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('baris Portofolio tetap ada (H3\')', (tester) async {
      await pumpFinanceBackend(tester, defaultRepo());
      expect(find.text('Portofolio'), findsOneWidget);
    });
  });

  group('satu kolom / teks besar / Mode contoh: nominal bila muat', () {
    testWidgets('360 dp teks 200%: nominal tampil, tanpa overflow', (
      tester,
    ) async {
      await pumpFinanceBackend(
        tester,
        defaultRepo(),
        size: const Size(360, 2400),
        textScale: 2,
      );
      await _reveal(tester);
      expect(find.textContaining('7.391.846.520'), findsWidgets);
      expect(find.textContaining('2.150.000'), findsWidgets);
      expect(_bars(tester), hasLength(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('320 dp teks 200% gelap: tanpa overflow', (tester) async {
      await pumpFinanceBackend(
        tester,
        defaultRepo(),
        size: const Size(320, 2400),
        textScale: 2,
        brightness: Brightness.dark,
      );
      await _reveal(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tersamar satu kolom: tanpa nominal baru, batang netral', (
      tester,
    ) async {
      await pumpFinanceBackend(
        tester,
        defaultRepo(),
        size: const Size(360, 2400),
        textScale: 2,
      );
      expect(find.text('Rp ••••', skipOffstage: false), findsNWidgets(2));
      expect(_bars(tester).every((b) => b.ratio == null), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Mode contoh: lebar penuh dengan nominal contoh', (
      tester,
    ) async {
      await pumpFinanceBackend(
        tester,
        sampleFixtureRepo(),
        sample: true,
        size: const Size(411, 2400),
      );
      await _reveal(tester);
      expect(_bars(tester), hasLength(2));
      expect(tester.takeException(), isNull);
    });
  });
}
