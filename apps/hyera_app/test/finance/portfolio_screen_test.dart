// app-v0.4.0 F3: S08b Detail Portofolio + Mode contoh.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/router.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/chat/presentation/chat_draft.dart';
import 'package:hyera_app/features/demo/sample_copy.dart';
import 'package:hyera_app/features/finance/application/finance_privacy.dart';
import 'package:hyera_app/features/finance/presentation/portfolio_screen.dart';

import 'fake_finance_repository.dart';
import 'finance_harness.dart';

/// Daftar gulir layar teratas (S08b bila terbuka, selain itu S08).
Finder _list() {
  final p = find.byType(PortfolioScreen);
  return p.evaluate().isNotEmpty
      ? find.descendant(of: p, matching: find.byType(ListView))
      : find.byType(ListView).last;
}

/// Ketuk tab di SegmentedButton (label yang sama muncul juga di ringkasan).
Future<void> _tapTab(WidgetTester tester, String label) async {
  final f = find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is SegmentedButton,
      skipOffstage: false,
    ),
    matching: find.text(label, skipOffstage: false),
  );
  // Daftar memuat malas: bila belum terbangun, gulir naik lalu turun.
  for (var i = 0; i < 40 && f.evaluate().isEmpty; i++) {
    await tester.drag(_list(), Offset(0, i < 20 ? 400 : -400));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  // Kontrol privasi berupa ikon mata (label lewat tooltip).
  final f = text.endsWith(' angka') ? find.byTooltip(text) : find.text(text);
  // ListView memuat malas: gulir sampai teksnya terbangun.
  for (var i = 0; i < 40 && f.evaluate().isEmpty; i++) {
    // Turun dulu, lalu naik (teks bisa berada di atas bagian yang terbangun).
    await tester.drag(_list(), Offset(0, i < 20 ? -300 : 300));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester) =>
    _tapText(tester, 'Tampilkan angka');

Future<void> _openDetail(WidgetTester tester) =>
    _tapText(tester, 'Lihat detail ›');

/// Untuk keadaan tanpa kartu di S08 (gagal/kosong): langsung ke S08b.
Future<void> _pushDetail(WidgetTester tester, Pumped p) async {
  unawaited(p.container.read(routerProvider).push(AppRoutes.financePortfolio));
  await tester.pumpAndSettle();
}

Map<String, Object?> _portfolioJson(
  void Function(Map<String, Object?> payload, Map<String, Object?> root) edit,
) {
  final root = jsonFixture('v1_finance_portfolio_partial.json');
  final payload = root['payload']! as Map<String, Object?>;
  edit(payload, root);
  return root;
}

FakeFinanceRepository _repoWith(Map<String, Object?> json) =>
    defaultRepo()..onPortfolio = (_) async => portfolioEnvelope(json);

void main() {
  group('navigasi dan struktur', () {
    testWidgets('kartu S08 → S08b; empat tab; Kembali ke S08', (tester) async {
      await pumpFinance(tester);
      await _openDetail(tester);
      expect(find.text('Detail portofolio'), findsOneWidget);
      for (final t in ['Saham', 'Kripto', 'Dividen', 'Terealisasi']) {
        expect(find.text(t), findsWidgets, reason: t);
      }
      await tester.tap(find.byKey(NavKeys.back));
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan'), findsOneWidget);
    });

    testWidgets('tanpa aksi beli/jual/ubah/hapus', (tester) async {
      await pumpFinance(tester);
      await _openDetail(tester);
      for (final t in ['Saham', 'Kripto', 'Dividen', 'Terealisasi']) {
        await _tapTab(tester, t);
        for (final label in [
          'Beli',
          'Jual',
          'Ubah',
          'Hapus',
          'Edit',
          'Tambah',
        ]) {
          expect(find.text(label), findsNothing, reason: '$t/$label');
        }
      }
    });

    testWidgets('Bahas di Chat: hanya membuka Chat, tanpa draf', (
      tester,
    ) async {
      final p = await pumpFinance(tester);
      await _openDetail(tester);
      await _tapText(tester, 'Bahas di Chat');
      final loc = p.container
          .read(routerProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path;
      expect(loc, AppRoutes.chat);
      expect(p.container.read(chatDraftProvider).text, isEmpty);
    });
  });

  group('privasi S08 = S08b', () {
    testWidgets('tersamar bawaan; status dibagi; tab dan layar tidak mereset', (
      tester,
    ) async {
      final p = await pumpFinance(tester, repo: sampleFixtureRepo());
      await _openDetail(tester);
      expect(find.byTooltip('Tampilkan angka'), findsOneWidget);
      expect(find.textContaining('11.800.000'), findsNothing);
      await _reveal(tester);
      expect(find.byTooltip('Sembunyikan angka'), findsOneWidget);
      await _tapTab(tester, 'Kripto');
      await _tapTab(tester, 'Dividen');
      expect(p.container.read(financeHiddenProvider), isFalse);
      await tester.tap(find.byKey(NavKeys.back));
      await tester.pumpAndSettle();
      expect(
        find.byTooltip('Sembunyikan angka'),
        findsOneWidget,
      ); // S08 mewarisi
      expect(p.container.read(financeHiddenProvider), isFalse);
    });

    testWidgets('background menyamarkan di S08b juga', (tester) async {
      await pumpFinance(tester, repo: sampleFixtureRepo());
      await _openDetail(tester);
      await _reveal(tester);
      expect(find.text('Rp 11.800.000'), findsWidgets);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.text('Rp 11.800.000'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Rp 11.800.000'), findsNothing);
      expect(find.byTooltip('Tampilkan angka'), findsOneWidget);
    });

    testWidgets(
      'tersamar: tanpa tanda, label Untung/Rugi, persen, lot, koin, kurs',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpFinance(tester, repo: sampleFixtureRepo());
        await _openDetail(tester);
        for (final tab in ['Saham', 'Kripto', 'Dividen', 'Terealisasi']) {
          await _tapTab(tester, tab);
          expect(find.textContaining('Untung '), findsNothing, reason: tab);
          expect(find.textContaining('Rugi'), findsNothing, reason: tab);
          expect(find.textContaining('\u2212'), findsNothing, reason: tab);
          expect(find.textContaining('+'), findsNothing, reason: tab);
          expect(
            find.textContaining(RegExp(r'\d+[.,]\d+%')),
            findsNothing,
            reason: tab,
          );
          expect(
            find.textContaining(RegExp(r'\d+ lot')),
            findsNothing,
            reason: tab,
          );
          expect(
            find.textContaining(RegExp(r'\d koin')),
            findsNothing,
            reason: tab,
          );
          expect(
            find.textContaining(RegExp(r'Rp \d')),
            findsNothing,
            reason: tab,
          );
          expect(
            find.textContaining(RegExp(r'USD \d')),
            findsNothing,
            reason: tab,
          );
          expect(
            find.bySemanticsLabel(RegExp(r'\d{1,3}(\.\d{3})+|\d+,\d+')),
            findsNothing,
            reason: tab,
          );
        }
        handle.dispose();
      },
    );

    testWidgets('placeholder tersamar sesuai format', (tester) async {
      await pumpFinance(tester, repo: sampleFixtureRepo());
      await _openDetail(tester);
      await _tapTab(tester, 'Saham');
      expect(find.text('•••• lot'), findsWidgets);
      expect(find.text('Rp ••••'), findsWidgets);
      await _tapTab(tester, 'Kripto');
      expect(find.text('•••• koin'), findsWidgets);
      expect(find.text('USD ••••'), findsWidgets);
      expect(find.textContaining('••%'), findsWidgets);
    });
  });

  group('coverage (A1) — hanya headline total', () {
    testWidgets(
      'sebagian ternilai: "Nilai terukur · n dari m posisi", terlihat saat tersamar',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpFinance(tester);
        expect(find.text('Nilai · 2/3 posisi'), findsOneWidget); // S08
        expect(find.text('Sebagian posisi belum ada harga'), findsOneWidget);
        await _openDetail(tester);
        expect(find.text('Nilai · 2/3 posisi'), findsOneWidget); // S08b
        expect(find.text('Sebagian posisi belum ada harga'), findsOneWidget);
        // Penjelasan panjang hanya di semantik (tidak tampil).
        expect(
          find.textContaining('Nilai yang ditampilkan hanya mencakup'),
          findsNothing,
        );
        expect(
          find.bySemanticsLabel(
            RegExp('Nilai yang ditampilkan hanya mencakup posisi'),
          ),
          findsOneWidget,
        );
        // Tanpa notice ganda.
        expect(
          find.textContaining('Sebagian data belum tersedia.'),
          findsNothing,
        );
        // Saham/kripto tanpa n/m.
        expect(find.textContaining('/3 posisi'), findsOneWidget);
        handle.dispose();
      },
    );

    testWidgets('semua ternilai: "Nilai", tanpa kata terukur', (tester) async {
      final j = _portfolioJson((payload, root) {
        root['status'] = 'ok';
        root['partial_reasons'] = <String>[];
        payload['coverage'] = {'total_positions': 3, 'valued_positions': 3};
      });
      await pumpFinance(tester, repo: _repoWith(j));
      await _openDetail(tester);
      expect(find.text('Nilai'), findsWidgets);
      expect(find.textContaining('terukur'), findsNothing);
      expect(find.textContaining('Sebagian'), findsNothing);
    });

    testWidgets('tak satu pun ternilai: "Nilai belum tersedia", bukan nol', (
      tester,
    ) async {
      final j = _portfolioJson((payload, root) {
        payload['coverage'] = {'total_positions': 3, 'valued_positions': 0};
        final total =
            (payload['overview']! as Map<String, Object?>)['total']!
                as Map<String, Object?>;
        total['value_now'] = null;
      });
      await pumpFinance(tester, repo: _repoWith(j));
      await _openDetail(tester);
      await _reveal(tester);
      expect(find.text('Nilai belum tersedia'), findsWidgets);
      expect(find.textContaining('terukur'), findsNothing);
    });
  });

  group('tab Saham dan Kripto', () {
    testWidgets('Saham (fixture §9): untung/rugi bertanda, nilai dari server', (
      tester,
    ) async {
      await pumpFinance(tester, repo: sampleFixtureRepo());
      await _openDetail(tester);
      await _tapTab(tester, 'Saham');
      await _reveal(tester);
      expect(find.text('DEMO-A'), findsOneWidget);
      expect(find.text('40 lot'), findsOneWidget);
      expect(find.text('Rp 7.600.000'), findsOneWidget);
      expect(find.text('\u2212Rp 400.000 / \u22125,00%'), findsOneWidget);
      expect(find.text('\u2212Rp 200.000 / \u221220,00%'), findsOneWidget);
    });

    testWidgets('Untung dan nol aktual dibedakan dari tidak tersedia', (
      tester,
    ) async {
      final j = _portfolioJson((payload, root) {
        final stocks = payload['stocks']! as List<Object?>;
        final s = stocks.first! as Map<String, Object?>;
        stocks.add({
          ...s,
          'symbol': 'DEMO-NOL',
          'pnl': {'amount': '0', 'currency': 'IDR', 'scale': 0},
          'pnl_pct': '0.00',
        });
        stocks.add({...s, 'symbol': 'DEMO-NULL', 'pnl': null, 'pnl_pct': null});
      });
      await pumpFinance(tester, repo: _repoWith(j));
      await _openDetail(tester);
      await _tapTab(tester, 'Saham');
      await _reveal(tester);
      expect(find.text('+Rp 1.000.000 / +10,00%'), findsOneWidget);
      expect(find.text('Rp 0 / 0,00%'), findsWidgets);
      expect(find.text('Belum tersedia'), findsWidgets);
    });

    testWidgets('Kripto: 8 desimal, harga belum ada tanpa nol palsu', (
      tester,
    ) async {
      await pumpFinance(tester); // fixture partial: koin tanpa harga
      await _openDetail(tester);
      await _tapTab(tester, 'Kripto');
      await _reveal(tester);
      expect(find.text('0,12345678 koin'), findsOneWidget);
      expect(find.text('Harga belum ada'), findsOneWidget);
      expect(find.text('Nilai dan hasil posisi belum tersedia.'), findsNothing);
      expect(find.text('USD 100'), findsOneWidget); // rata-rata tetap tampil
      expect(find.text('Rp 0'), findsNothing);
      expect(find.textContaining('0,00%'), findsNothing);
    });

    testWidgets('Kripto (fixture §9): nilai IDR dan persen dari server', (
      tester,
    ) async {
      await pumpFinance(tester, repo: sampleFixtureRepo());
      await _openDetail(tester);
      await _tapTab(tester, 'Kripto');
      await _reveal(tester);
      expect(find.text('0,05000000 koin'), findsOneWidget);
      expect(find.text('USD 3.750,00'), findsOneWidget);
      expect(find.text('USD 4.250,00'), findsOneWidget);
      expect(find.text('Rp 3.400.000'), findsWidgets);
      expect(find.text('+13,33%'), findsOneWidget);
      expect(find.text('Harga belum ada'), findsOneWidget); // DEMO-D
    });

    testWidgets('kurs hanya di tab Kripto; tersamar Rp ••••', (tester) async {
      await pumpFinance(tester, repo: sampleFixtureRepo());
      await _openDetail(tester);
      expect(find.text('Kurs USD/IDR'), findsNothing);
      await _tapTab(tester, 'Dividen');
      expect(find.text('Kurs USD/IDR'), findsNothing);
      await _tapTab(tester, 'Kripto');
      expect(find.text('Kurs USD/IDR'), findsOneWidget);
      expect(
        find.text('Kurs yang digunakan dalam valuasi server.'),
        findsNothing,
      );
      expect(find.textContaining('16.000'), findsNothing);
      await _reveal(tester);
      expect(find.text('Rp 16.000'), findsOneWidget);
    });

    testWidgets('kurs tidak ada: "Kurs belum tersedia."', (tester) async {
      final j = _portfolioJson((payload, root) {
        payload['fx'] = {'pair': 'USD/IDR', 'rate': null, 'as_of': null};
      });
      await pumpFinance(tester, repo: _repoWith(j));
      await _openDetail(tester);
      await _tapTab(tester, 'Kripto');
      expect(find.text('Kurs belum tersedia.'), findsOneWidget);
    });

    testWidgets('empty per kelompok', (tester) async {
      final j = _portfolioJson((payload, root) {
        payload['stocks'] = <Object?>[];
        payload['crypto'] = <Object?>[];
      });
      await pumpFinance(tester, repo: _repoWith(j));
      await _openDetail(tester);
      await _tapTab(tester, 'Saham');
      expect(find.text('Belum ada posisi saham'), findsOneWidget);
      await _tapTab(tester, 'Kripto');
      expect(find.text('Belum ada posisi kripto'), findsOneWidget);
    });
  });

  group('tab Dividen dan Terealisasi', () {
    testWidgets('Seluruh riwayat, total dan daftar dari server', (
      tester,
    ) async {
      await pumpFinance(tester, repo: sampleFixtureRepo());
      await _openDetail(tester);
      await _reveal(tester);
      await _tapTab(tester, 'Dividen');
      expect(find.textContaining('Seluruh riwayat'), findsWidgets);
      expect(find.text('Rp 100.000'), findsWidgets);
      expect(find.text('Rp 25'), findsOneWidget);
      expect(find.textContaining('Bulan ini'), findsNothing);
      await _tapTab(tester, 'Terealisasi');
      expect(find.textContaining('Seluruh riwayat'), findsWidgets);
      expect(find.text('+Rp 300.000'), findsWidgets);
      expect(find.text('DEMO-E · 8 Des 2026'), findsOneWidget);
    });

    testWidgets(
      'daftar terpotong: keterangan netral, total tetap dari server',
      (tester) async {
        final j = _portfolioJson((payload, root) {
          (payload['dividends']! as Map<String, Object?>)['items_truncated'] =
              true;
          (payload['realized']! as Map<String, Object?>)['items_truncated'] =
              true;
        });
        await pumpFinance(tester, repo: _repoWith(j));
        await _openDetail(tester);
        await _tapTab(tester, 'Dividen');
        expect(find.text('Daftar tidak lengkap.'), findsOneWidget);
        await _tapTab(tester, 'Terealisasi');
        expect(find.text('Daftar tidak lengkap.'), findsOneWidget);
      },
    );

    testWidgets('kosong dikonfirmasi server', (tester) async {
      final j = _portfolioJson((payload, root) {
        final zero = {'amount': '0', 'currency': 'IDR', 'scale': 0};
        payload['dividends'] = {
          'total': zero,
          'by_symbol': <Object?>[],
          'items': <Object?>[],
        };
        payload['realized'] = {'total': zero, 'items': <Object?>[]};
      });
      await pumpFinance(tester, repo: _repoWith(j));
      await _openDetail(tester);
      await _tapTab(tester, 'Dividen');
      expect(find.text('Belum ada catatan dividen'), findsOneWidget);
      await _tapTab(tester, 'Terealisasi');
      expect(find.text('Belum ada hasil terealisasi'), findsOneWidget);
    });
  });

  group('gagal per bagian dan keseluruhan', () {
    testWidgets(
      'section_failed: tab tetap terbuka, bukan empty, bagian lain utuh',
      (tester) async {
        final j = _portfolioJson((payload, root) {
          root['partial_reasons'] = [
            'section_failed:dividends',
            'section_failed:realized',
          ];
          payload['dividends'] = null;
          payload['realized'] = null;
          payload['coverage'] = {'total_positions': 3, 'valued_positions': 3};
        });
        await pumpFinance(tester, repo: _repoWith(j));
        await _openDetail(tester);
        expect(
          find.textContaining('Sebagian data belum tersedia.'),
          findsOneWidget,
        );
        await _tapTab(tester, 'Saham');
        expect(find.text('DEMO-AAA'), findsOneWidget); // Saham utuh
        await _tapTab(tester, 'Dividen');
        expect(find.text('Data dividen belum dapat dimuat.'), findsOneWidget);
        expect(find.text('Belum ada catatan dividen'), findsNothing);
        await _tapTab(tester, 'Terealisasi');
        expect(
          find.text('Data hasil terealisasi belum dapat dimuat.'),
          findsOneWidget,
        );
        expect(find.text('Belum ada hasil terealisasi'), findsNothing);
        expect(find.text('Coba lagi'), findsOneWidget);
      },
    );

    testWidgets(
      'error total: "Portofolio belum dapat dimuat" + Coba lagi, tanpa data contoh',
      (tester) async {
        var fail = true;
        final repo = defaultRepo()
          ..onPortfolio = (_) async {
            if (fail) throw ApiFailure.fromCode(ApiErrorCode.readUnavailable);
            return portfolioEnvelope();
          };
        final p = await pumpFinance(tester, repo: repo);
        await _pushDetail(tester, p);
        expect(find.text('Portofolio belum dapat dimuat'), findsWidgets);
        expect(find.text('Mode contoh'), findsNothing);
        expect(find.text('DEMO-A'), findsNothing);
        expect(find.text('Rp 0'), findsNothing);
        fail = false;
        await _tapText(tester, 'Coba lagi');
        expect(find.text('Portofolio belum dapat dimuat'), findsNothing);
        expect(find.text('Nilai · 2/3 posisi'), findsOneWidget);
      },
    );

    testWidgets('empty dikonfirmasi server', (tester) async {
      final j = _portfolioJson((payload, root) {
        root['status'] = 'empty';
        root['partial_reasons'] = <String>[];
      });
      final p = await pumpFinance(tester, repo: _repoWith(j));
      await _pushDetail(tester, p);
      expect(find.text('Belum ada data portofolio'), findsWidgets);
    });
  });

  group('waktu harga dan muat ulang', () {
    testWidgets('basi: "Harga belum diperbarui · waktu"', (tester) async {
      await pumpFinance(tester); // freshness stale
      await _openDetail(tester);
      expect(find.textContaining('Harga belum diperbarui · '), findsOneWidget);
      expect(find.textContaining('realtime'), findsNothing);
      expect(find.textContaining('Real-time'), findsNothing);
    });

    testWidgets('tak diketahui: tanpa klaim, "Waktu harga belum diketahui"', (
      tester,
    ) async {
      final j = _portfolioJson((payload, root) {
        root['freshness'] = 'unknown';
        root['source_as_of'] = {'prices': null};
      });
      await pumpFinance(tester, repo: _repoWith(j));
      await _openDetail(tester);
      expect(find.text('Waktu harga belum diketahui'), findsOneWidget);
    });

    testWidgets('segar: "Harga per waktu"', (tester) async {
      final j = _portfolioJson((payload, root) {
        root['freshness'] = 'fresh';
      });
      await pumpFinance(tester, repo: _repoWith(j));
      await _openDetail(tester);
      expect(find.textContaining('Harga per '), findsOneWidget);
    });

    testWidgets('tarik-untuk-muat-ulang S08b: konten tetap, privasi tetap', (
      tester,
    ) async {
      final p = await pumpFinance(tester, repo: sampleFixtureRepo());
      await _openDetail(tester);
      await _reveal(tester);
      await tester.fling(
        find.descendant(
          of: find.byType(PortfolioScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, 500),
        1500,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(p.repo.calls.where((c) => c == 'pf:nc'), hasLength(1));
      expect(find.text('Data sudah tersedia.'), findsOneWidget);
      expect(find.text('Rp 11.800.000'), findsWidgets);
      expect(p.container.read(financeHiddenProvider), isFalse);
    });
  });

  group('tata letak', () {
    for (final w in [320.0, 360.0]) {
      testWidgets('${w.toInt()} dp teks 200%: semua tab tanpa overflow', (
        tester,
      ) async {
        await pumpFinance(
          tester,
          repo: sampleFixtureRepo(),
          size: Size(w, 800),
          textScale: 2,
        );
        await _openDetail(tester);
        await _reveal(tester);
        for (final tab in ['Saham', 'Kripto', 'Dividen', 'Terealisasi']) {
          await _tapTab(tester, tab);
          for (var i = 0; i < 3; i++) {
            await tester.drag(_list(), const Offset(0, -700));
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull, reason: '$tab @ $w');
        }
      });
    }

    testWidgets('nominal sangat besar + 8 desimal tanpa overflow', (
      tester,
    ) async {
      final j = _portfolioJson((payload, root) {
        final total =
            (payload['overview']! as Map<String, Object?>)['total']!
                as Map<String, Object?>;
        total['value_now'] = {
          'amount': '98765432109876543210987654321',
          'currency': 'IDR',
          'scale': 0,
        };
        ((payload['crypto']! as List<Object?>).first!
                as Map<String, Object?>)['quantity'] =
            '12345678.12345678';
      });
      await pumpFinance(tester, repo: _repoWith(j), size: const Size(320, 800));
      await _openDetail(tester);
      await _reveal(tester);
      expect(
        find.text('Rp 98.765.432.109.876.543.210.987.654.321'),
        findsOneWidget,
      );
      await _tapTab(tester, 'Kripto');
      expect(find.text('12.345.678,12345678 koin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Mode contoh (F6)', () {
    testWidgets(
      'S08 tetap tampilan contoh lama; S08b memakai fixture §9 berlabel',
      (tester) async {
        await pumpFinance(tester, sample: true);
        expect(find.text(SampleCopy.banner), findsOneWidget);
        // Tampilan contoh lama utuh (tanpa data server).
        expect(find.text('Selisih Rp 3.333.000'), findsOneWidget);
        await _tapText(tester, 'Lihat detail portofolio contoh');
        expect(find.text('Detail portofolio'), findsOneWidget);
        expect(find.text(SampleCopy.banner), findsOneWidget);
        await _reveal(tester);
        expect(find.text('Rp 11.800.000'), findsWidgets);
        expect(find.text('Nilai · 3/4 posisi'), findsOneWidget);
      },
    );

    testWidgets('fixture contoh terisolasi: mati → tidak pernah muncul', (
      tester,
    ) async {
      final p = await pumpFinance(tester);
      expect(find.text(SampleCopy.banner), findsNothing);
      expect(find.textContaining('DEMO-A'), findsNothing);
      expect(p.repo.calls, isNotEmpty);
    });

    testWidgets('produksi gagal TIDAK jatuh ke data contoh', (tester) async {
      final repo = defaultRepo()
        ..onPortfolio = (_) async =>
            throw ApiFailure.fromCode(ApiErrorCode.readUnavailable);
      await pumpFinance(tester, repo: repo);
      expect(find.text('Portofolio belum dapat dimuat'), findsOneWidget);
      expect(find.text(SampleCopy.banner), findsNothing);
      await _reveal(tester);
      expect(find.textContaining('11.800.000'), findsNothing);
    });
  });

  group('hierarki visual (H1–H6)', () {
    testWidgets(
      'S08b langsung bertab: Total | Kripto | Saham | Dividen | Terealisasi',
      (tester) async {
        await pumpFinance(
          tester,
          repo: sampleFixtureRepo(),
          size: const Size(360, 800),
        );
        await _openDetail(tester);
        final seg = find.byWidgetPredicate((w) => w is SegmentedButton);
        expect(seg, findsOneWidget);
        final labels = [
          for (final t in [
            'Total',
            'Kripto',
            'Saham',
            'Dividen',
            'Terealisasi',
          ])
            tester.getRect(
              find.descendant(
                of: seg,
                matching: find.text(t, skipOffstage: false),
              ),
            ),
        ];
        // Urutan kiri → kanan sesuai keputusan owner.
        for (var i = 1; i < labels.length; i++) {
          expect(labels[i].left, greaterThan(labels[i - 1].left));
        }
        // Total (tab awal) dan Kripto terlihat tanpa menggulir; tab ada di atas
        // lipatan layar.
        expect(labels[0].bottom, lessThan(200));
        expect(labels[1].right, lessThanOrEqualTo(360));
        // Tab dapat digulir mendatar (5 tab) dan ikon mata ada di barisnya.
        expect(
          find.ancestor(
            of: seg,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is SingleChildScrollView &&
                  w.scrollDirection == Axis.horizontal,
            ),
          ),
          findsOneWidget,
        );
        expect(find.byTooltip('Tampilkan angka'), findsOneWidget);
        // Kartu ringkasan terpisah di atas tab sudah dihapus: judul kartu
        // "Portofolio" tidak muncul di S08b.
        expect(
          find.descendant(
            of: find.byType(PortfolioScreen),
            matching: find.text('Portofolio'),
          ),
          findsNothing,
        );
      },
    );

    testWidgets('satu headline per kartu: nilai terbesar di ringkasan', (
      tester,
    ) async {
      await pumpFinance(tester, repo: sampleFixtureRepo());
      await _reveal(tester);
      double size(String text) {
        final e = tester.element(find.text(text).first);
        final w = e.widget as Text;
        final base = DefaultTextStyle.of(e).style;
        return (w.style == null ? base : base.merge(w.style)).fontSize!;
      }

      // S08: Selisih = headline; pemasukan sekunder lebih kecil.
      expect(size('Rp 3.333.000'), greaterThan(size('Rp 5.555.000')));
      // Kartu Portofolio: nilai = headline; saham sekunder lebih kecil.
      expect(size('Rp 11.800.000'), greaterThan(size('Rp 8.400.000')));
    });

    testWidgets(
      'posisi: ticker + nilai di baris pertama, label di atas nilai',
      (tester) async {
        await pumpFinance(tester, repo: sampleFixtureRepo());
        await _openDetail(tester);
        await _tapTab(tester, 'Saham');
        await _reveal(tester);
        final ticker = tester.getRect(find.text('DEMO-A'));
        final value = tester.getRect(find.text('Rp 7.600.000'));
        expect(
          (ticker.top - value.top).abs(),
          lessThan(4),
          reason: '$ticker $value',
        );
        final label = tester.getRect(find.text('Lot').first);
        final lots = tester.getRect(find.text('40 lot'));
        expect(lots.top, greaterThanOrEqualTo(label.bottom - 1));
        expect(lots.left, closeTo(label.left, 1));
      },
    );

    testWidgets('notice partial ringkas: ikon info, tanpa blok latar', (
      tester,
    ) async {
      await pumpFinance(tester, repo: sampleFixtureRepo());
      await _openDetail(tester);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
      expect(find.text('Sebagian posisi belum ada harga'), findsOneWidget);
    });

    testWidgets('teks 200%: grid metrik jadi satu kolom tanpa overflow', (
      tester,
    ) async {
      await pumpFinance(
        tester,
        repo: sampleFixtureRepo(),
        size: const Size(360, 1600),
        textScale: 2,
      );
      await _openDetail(tester);
      await _reveal(tester);
      final a = tester.getRect(find.text('Modal').first);
      final b = tester.getRect(find.text('Belum terealisasi').first);
      expect(b.top, greaterThan(a.top)); // bertumpuk, bukan berdampingan
      expect(tester.takeException(), isNull);
    });
  });
}
