// app-v0.4.2 FV-01: V1 (Ringkasan) dan V2 (Per kategori) di S08.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/theme/app_tokens.dart';
import 'package:hyera_app/features/finance/presentation/visual_scale.dart';

import 'fake_finance_repository.dart';
import 'finance_harness.dart';

Map<String, Object?> _money(String amount) => {
  'amount': amount,
  'currency': 'IDR',
  'scale': 0,
};

Map<String, Object?> _category(String name, String income, String expense) => {
  'name': name,
  'income': _money(income),
  'expense': _money(expense),
};

FakeFinanceRepository _repo({
  String income = '1000',
  String expense = '250',
  List<Map<String, Object?>>? categories,
}) {
  final j = jsonFixture('v1_finance_summary_ok.json');
  final payload = Map<String, Object?>.from(j['payload']! as Map);
  payload['income'] = _money(income);
  payload['expense'] = _money(expense);
  if (categories != null) payload['by_category'] = categories;
  j['payload'] = payload;
  return FakeFinanceRepository(
    onSummary: (_, _) async => summaryEnvelope(j),
    onTransactions: (_, _, _) async => transactionsEnvelope(),
    onTransaction: (_) async => transactionEnvelope(),
    onPortfolio: (_) async => portfolioEnvelope(),
  );
}

List<RatioBar> _bars(WidgetTester tester) =>
    tester.widgetList<RatioBar>(find.byType(RatioBar)).toList();

double? _ratioOf(RatioBar b) => b.ratio?.valueForTest;

bool _isPlaceholder(RatioBar b) => b.ratio == null && b.color == null;

Future<void> _reveal(WidgetTester tester) async {
  final f = find.byTooltip('Tampilkan angka');
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

void main() {
  group('V1 Ringkasan', () {
    testWidgets('terlihat: skala bersama, primary dan chartSecondary', (
      tester,
    ) async {
      await pumpFinance(tester, repo: _repo(categories: const []));
      await _reveal(tester);
      final bars = _bars(tester);
      expect(bars, hasLength(2));
      expect(_ratioOf(bars[0]), 1.0);
      expect(_ratioOf(bars[1]), closeTo(0.25, 1e-12));
      final scheme = Theme.of(tester.element(find.byType(RatioBar).first));
      expect(bars[0].color, scheme.colorScheme.primary);
      expect(bars[1].color, SanctuaryPalette.light.chartSecondary);
      // Bukan hijau/merah untung-rugi.
      for (final b in bars) {
        expect(b.color, isNot(SanctuaryPalette.light.success));
        expect(b.color, isNot(SanctuaryPalette.light.error));
      }
      // Nominal tetap teks dari server.
      expect(find.text('Rp 1.000'), findsWidgets);
      expect(find.text('Rp 250'), findsWidgets);
    });

    testWidgets('pengeluaran lebih besar: pemasukan yang lebih pendek', (
      tester,
    ) async {
      await pumpFinance(
        tester,
        repo: _repo(income: '100', expense: '400', categories: const []),
      );
      await _reveal(tester);
      final bars = _bars(tester);
      expect(_ratioOf(bars[0]), closeTo(0.25, 1e-12));
      expect(_ratioOf(bars[1]), 1.0);
    });

    testWidgets('nol aktual → track kosong (rasio 0), bukan tanpa batang', (
      tester,
    ) async {
      await pumpFinance(
        tester,
        repo: _repo(income: '500', expense: '0', categories: const []),
      );
      await _reveal(tester);
      final bars = _bars(tester);
      expect(bars, hasLength(2));
      expect(_ratioOf(bars[1]), 0.0);
    });

    testWidgets('semua nol: tanpa NaN, kedua track kosong', (tester) async {
      await pumpFinance(
        tester,
        repo: _repo(income: '0', expense: '0', categories: const []),
      );
      await _reveal(tester);
      final bars = _bars(tester);
      expect(bars.map(_ratioOf), everyElement(0.0));
      expect(tester.takeException(), isNull);
    });

    // Nilai rusak ditolak model sebelum sampai UI (unit test helper menutupnya);
    // yang bisa sampai ke UI adalah nilai negatif.
    for (final bad in ['-5']) {
      testWidgets('nilai "$bad" tidak valid → tanpa perbandingan, teks saja', (
        tester,
      ) async {
        await pumpFinance(
          tester,
          repo: _repo(expense: bad, categories: const []),
        );
        await _reveal(tester);
        expect(find.byType(RatioBar), findsNothing);
        expect(find.text('Rp 1.000'), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('tersamar: batang netral berpanjang tetap, tanpa rasio', (
      tester,
    ) async {
      await pumpFinance(tester, repo: _repo(categories: const []));
      final bars = _bars(tester);
      expect(bars, hasLength(2));
      expect(bars.every(_isPlaceholder), isTrue);
      // Tanpa angka asli di layar.
      expect(find.text('Rp 1.000'), findsNothing);
      expect(find.text('Rp 250'), findsNothing);
    });

    testWidgets('batang tidak masuk pohon semantik', (tester) async {
      await pumpFinance(tester, repo: _repo(categories: const []));
      for (final e in find.byType(RatioBar).evaluate()) {
        expect(
          find.descendant(
            of: find.byWidget(e.widget),
            matching: find.byType(ExcludeSemantics),
          ),
          findsWidgets,
        );
      }
    });

    testWidgets('tidak ada request tambahan saat mata dibuka/ditutup', (
      tester,
    ) async {
      final p = await pumpFinance(tester, repo: _repo(categories: const []));
      final before = List<String>.of(p.repo.calls);
      await _reveal(tester);
      await tester.tap(find.byTooltip('Sembunyikan angka').first);
      await tester.pumpAndSettle();
      expect(p.repo.calls, before);
    });

    testWidgets('menyembunyikan: satu frame langsung netral, tanpa antara', (
      tester,
    ) async {
      await pumpFinance(tester, repo: _repo(categories: const []));
      await _reveal(tester);
      expect(_bars(tester).any(_isPlaceholder), isFalse);
      await tester.tap(find.byTooltip('Sembunyikan angka').first);
      await tester.pump(); // tepat satu frame
      expect(_bars(tester).every(_isPlaceholder), isTrue);
      await tester.pump(const Duration(milliseconds: 16));
      expect(_bars(tester).every(_isPlaceholder), isTrue);
    });
  });

  group('V2 Per kategori', () {
    final cats = [
      _category('K-Satu', '0', '100'),
      _category('K-Dua', '0', '1000'),
      _category('K-Tiga', '0', '500'),
      _category('K-Masuk', '9999', '0'),
    ];

    testWidgets('urutan server dipertahankan; batang tidak harus menurun', (
      tester,
    ) async {
      await pumpFinance(
        tester,
        repo: _repo(income: '1', expense: '1', categories: cats),
      );
      await _reveal(tester);
      final names = tester
          .widgetList<Text>(find.textContaining('K-'))
          .map((t) => t.data)
          .toList();
      expect(names, ['K-Satu', 'K-Dua', 'K-Tiga', 'K-Masuk']);
      final category = _bars(
        tester,
      ).where((b) => b.size == BarSize.category).toList();
      // K-Masuk (hanya pemasukan) tanpa batang pengeluaran.
      expect(category.map(_ratioOf).toList(), [
        closeTo(0.1, 1e-12),
        1.0,
        closeTo(0.5, 1e-12),
      ]);
      for (final b in category) {
        expect(b.color, SanctuaryPalette.light.chartSecondary);
      }
    });

    testWidgets('tersamar: urutan sama, batang netral berpanjang tetap', (
      tester,
    ) async {
      await pumpFinance(
        tester,
        repo: _repo(income: '1', expense: '1', categories: cats),
      );
      final category = _bars(
        tester,
      ).where((b) => b.size == BarSize.category).toList();
      expect(category, hasLength(3));
      expect(category.every(_isPlaceholder), isTrue);
    });

    testWidgets('pengeluaran negatif → tanpa batang', (tester) async {
      await pumpFinance(
        tester,
        repo: _repo(
          income: '1',
          expense: '1',
          categories: [
            _category('K-Negatif', '0', '-50'),
            _category('K-Ok', '0', '50'),
          ],
        ),
      );
      await _reveal(tester);
      final category = _bars(
        tester,
      ).where((b) => b.size == BarSize.category).toList();
      expect(category, hasLength(1));
      expect(_ratioOf(category.single), 1.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('semua pengeluaran nol: tanpa batang, tanpa NaN', (
      tester,
    ) async {
      await pumpFinance(
        tester,
        repo: _repo(
          income: '1',
          expense: '1',
          categories: [_category('K-A', '5', '0'), _category('K-B', '7', '0')],
        ),
      );
      await _reveal(tester);
      expect(_bars(tester).where((b) => b.size == BarSize.category), isEmpty);
      expect(tester.takeException(), isNull);
    });
  });
}
