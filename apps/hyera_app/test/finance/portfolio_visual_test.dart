// app-v0.4.2: V3 donat (halaman Total) dan V4 batang hasil (Saham/Kripto).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/theme/app_tokens.dart';
import 'package:hyera_app/features/finance/domain/finance_models.dart';
import 'package:hyera_app/features/finance/presentation/visual_scale.dart';

import 'finance_harness.dart';
import 'viz_fixtures.dart';

Future<Pumped> _open(
  WidgetTester tester,
  ReadEnvelope<PortfolioPayload> env, {
  Brightness brightness = Brightness.light,
  Size size = const Size(400, 1500),
  double textScale = 1,
}) async {
  final p = await pumpFinance(
    tester,
    repo: portfolioRepo(env),
    brightness: brightness,
    size: size,
    textScale: textScale,
  );
  final detail = find.text('Lihat detail ›');
  await tester.ensureVisible(detail.first);
  await tester.pumpAndSettle();
  await tester.tap(detail.first);
  await tester.pumpAndSettle();
  return p;
}

Future<void> _goTo(WidgetTester tester, int index) async {
  final dot = find.byKey(ValueKey('finance-dot-$index'), skipOffstage: false);
  await tester.ensureVisible(dot);
  await tester.pumpAndSettle();
  await tester.tap(dot);
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester) async {
  final eyes = find.byTooltip('Tampilkan angka');
  // Ikon kartu aktif: yang paling kanan di dalam viewport.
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

DonutRing? _donut(WidgetTester tester) {
  final f = find.byType(DonutRing);
  return f.evaluate().isEmpty ? null : tester.widget<DonutRing>(f.first);
}

double? _first(DonutRing d) => d.shares?.first.valueForTest;
double? _second(DonutRing d) => d.shares?.second.valueForTest;

void main() {
  group('V3 donat', () {
    testWidgets('ok + valid: donat dari total server, warna kategori', (
      tester,
    ) async {
      await _open(tester, okPortfolio());
      await _reveal(tester);
      final d = _donut(tester)!;
      expect(_first(d), closeTo(11 / 14, 1e-9));
      expect(_second(d), closeTo(3 / 14, 1e-9));
      expect(d.firstColor, SanctuaryPalette.light.primary);
      expect(d.secondColor, SanctuaryPalette.light.chartSecondary);
      // Nilai tampil dari server; App tidak menulis persen.
      expect(find.text('Rp 14.000.000'), findsWidgets);
      expect(find.text('Rp 11.000.000'), findsWidgets);
      expect(find.text('Rp 3.000.000'), findsWidgets);
      expect(find.textContaining('%'), findsNothing);
    });

    testWidgets('partial → fallback teks: legenda tanpa donat', (tester) async {
      await _open(tester, okPortfolio(status: 'partial', valuedPositions: 3));
      await _reveal(tester);
      expect(find.byType(DonutRing), findsNothing);
      expect(find.text('Saham'), findsWidgets);
      expect(find.text('Rp 11.000.000'), findsWidgets);
      expect(find.text('Rp 3.000.000'), findsWidgets);
    });

    testWidgets('coverage belum lengkap → fallback teks', (tester) async {
      await _open(tester, okPortfolio(valuedPositions: 2));
      await _reveal(tester);
      expect(find.byType(DonutRing), findsNothing);
      expect(find.text('Rp 3.000.000'), findsWidgets);
    });

    testWidgets('salah satu kelompok null → fallback; null tidak jadi nol', (
      tester,
    ) async {
      await _open(tester, okPortfolio(crypto: null));
      await _reveal(tester);
      expect(find.byType(DonutRing), findsNothing);
      expect(find.text('Belum tersedia'), findsWidgets);
    });

    testWidgets('kelompok melebihi total (tidak konsisten) → fallback', (
      tester,
    ) async {
      await _open(
        tester,
        okPortfolio(stocks: '80', crypto: '80', total: '100'),
      );
      await _reveal(tester);
      expect(find.byType(DonutRing), findsNothing);
    });

    testWidgets('kedua kelompok nol → cincin kosong, tanpa NaN', (
      tester,
    ) async {
      await _open(tester, okPortfolio(stocks: '0', crypto: '0', total: '0'));
      await _reveal(tester);
      final d = _donut(tester)!;
      expect(_first(d), 0.0);
      expect(_second(d), 0.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('satu kelompok nol → satu segmen', (tester) async {
      await _open(
        tester,
        okPortfolio(stocks: '0', crypto: '500', total: '500'),
      );
      await _reveal(tester);
      final d = _donut(tester)!;
      expect(_first(d), 0.0);
      expect(_second(d), 1.0);
    });

    testWidgets('tersamar: cincin netral utuh, legenda Rp ••••', (
      tester,
    ) async {
      await _open(tester, okPortfolio());
      final d = _donut(tester)!;
      expect(d.shares, isNull);
      expect(d.firstColor, isNull);
      expect(find.text('Rp ••••'), findsWidgets);
      expect(find.text('Rp 11.000.000'), findsNothing);
      expect(find.text('Rp 14.000.000'), findsNothing);
    });

    testWidgets('tersamar sebagai fallback tetap tanpa donat bila tak layak', (
      tester,
    ) async {
      await _open(tester, okPortfolio(status: 'partial'));
      expect(find.byType(DonutRing), findsNothing);
    });

    testWidgets('menyembunyikan: satu frame langsung cincin netral', (
      tester,
    ) async {
      await _open(tester, okPortfolio());
      await _reveal(tester);
      expect(_donut(tester)!.shares, isNotNull);
      await tester.tap(find.byTooltip('Sembunyikan angka').last);
      await tester.pump();
      expect(_donut(tester)!.shares, isNull);
    });

    testWidgets('tanpa request tambahan; donat keluar dari semantik', (
      tester,
    ) async {
      final p = await _open(tester, okPortfolio());
      final before = List<String>.of(p.repo.calls);
      await _reveal(tester);
      expect(p.repo.calls, before);
      expect(
        find.descendant(
          of: find.byType(DonutRing),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
    });

    testWidgets('teks 200% 360 dp: tanpa overflow', (tester) async {
      await _open(
        tester,
        okPortfolio(),
        size: const Size(360, 1700),
        textScale: 2,
      );
      await _reveal(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(DonutRing), findsOneWidget);
    });
  });

  group('V4 batang hasil', () {
    List<DivergentBar> bars(WidgetTester tester) =>
        tester.widgetList<DivergentBar>(find.byType(DivergentBar)).toList();

    testWidgets(
      'Saham: panjang dari |persen|, arah dari tanda, skala halaman',
      (tester) async {
        await _open(tester, okPortfolio(stockPcts: ['10.00', '-5.00']));
        await _goTo(tester, 2);
        await _reveal(tester);
        final b = bars(tester);
        expect(b, hasLength(2));
        expect(b[0].value!.negative, isFalse);
        expect(b[0].value!.magnitude.valueForTest, 1.0);
        expect(b[1].value!.negative, isTrue);
        expect(b[1].value!.magnitude.valueForTest, closeTo(0.5, 1e-12));
        expect(b[0].positiveColor, SanctuaryPalette.light.success);
        expect(b[1].negativeColor, SanctuaryPalette.light.error);
        expect(
          find.text(
            'Panjang batang memakai skala yang sama dalam halaman ini.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('Kripto punya skala sendiri (A6), persen negatif ke kiri', (
      tester,
    ) async {
      await _open(
        tester,
        okPortfolio(
          stockPcts: ['40.00', '10.00'],
          cryptoPcts: ['-20.00', '5.00'],
        ),
      );
      await _goTo(tester, 1);
      await _reveal(tester);
      final b = bars(tester);
      expect(b, hasLength(2));
      expect(b[0].value!.negative, isTrue);
      expect(b[0].value!.magnitude.valueForTest, 1.0); // domain = 20, bukan 40
      expect(b[1].value!.magnitude.valueForTest, closeTo(0.25, 1e-12));
      expect(
        find.text('Panjang batang memakai skala yang sama dalam halaman ini.'),
        findsOneWidget,
      );
    });

    testWidgets('pnlPct null → "Hasil belum tersedia", tanpa batang', (
      tester,
    ) async {
      await _open(tester, okPortfolio(stockPcts: [null, '8.00']));
      await _goTo(tester, 2);
      await _reveal(tester);
      expect(bars(tester), hasLength(1));
      expect(find.text('Hasil belum tersedia'), findsOneWidget);
    });

    testWidgets('semua persen nol: panjang 0, tanpa NaN', (tester) async {
      await _open(tester, okPortfolio(stockPcts: ['0.00', '0']));
      await _goTo(tester, 2);
      await _reveal(tester);
      for (final b in bars(tester)) {
        expect(b.value!.magnitude.valueForTest, 0.0);
        expect(b.value!.negative, isFalse);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('tersamar: batang netral, tanpa arah, tanpa catatan skala', (
      tester,
    ) async {
      await _open(tester, okPortfolio(stockPcts: ['10.00', '-5.00']));
      await _goTo(tester, 2);
      final b = bars(tester);
      expect(b, hasLength(2));
      expect(b.every((x) => x.value == null), isTrue);
      expect(find.textContaining('skala'), findsNothing);
      expect(find.textContaining('••%'), findsWidgets);
    });

    testWidgets('batang tidak masuk semantik dan tanpa request baru', (
      tester,
    ) async {
      final p = await _open(tester, okPortfolio());
      await _goTo(tester, 2);
      final before = List<String>.of(p.repo.calls);
      await _reveal(tester);
      expect(p.repo.calls, before);
      expect(
        find.descendant(
          of: find.byType(DivergentBar).first,
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
    });

    testWidgets('menyembunyikan: satu frame langsung netral', (tester) async {
      await _open(tester, okPortfolio());
      await _goTo(tester, 2);
      await _reveal(tester);
      expect(bars(tester).every((x) => x.value != null), isTrue);
      await tester.tap(find.byTooltip('Sembunyikan angka').last);
      await tester.pump();
      expect(bars(tester).every((x) => x.value == null), isTrue);
    });
  });
}
