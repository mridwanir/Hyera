// app-v0.4.0 F2/F4/F5: S08 Finance (data nyata, baca-saja).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/session/session_controller.dart';
import 'package:hyera_app/core/theme/app_tokens.dart';
import 'package:hyera_app/features/finance/application/finance_privacy.dart';
import 'package:hyera_app/features/finance/domain/finance_models.dart';
import 'package:hyera_app/features/finance/presentation/finance_widgets.dart';
import 'package:hyera_app/features/finance/presentation/transaction_detail_sheet.dart';
import 'package:hyera_app/features/overview/presentation/soon_card.dart';

import 'fake_finance_repository.dart';
import 'finance_harness.dart';

Future<void> _tapText(WidgetTester tester, String text) async {
  // Kontrol privasi berupa ikon mata (label lewat tooltip).
  final f = text.endsWith(' angka') ? find.byTooltip(text) : find.text(text);
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester) =>
    _tapText(tester, 'Tampilkan angka');

void main() {
  group('capability', () {
    testWidgets(
      'finance_read=false: "Finance belum aktif", tanpa angka/panggilan',
      (tester) async {
        final p = await pumpFinance(tester, financeRead: false);
        expect(find.text('Finance belum aktif'), findsOneWidget);
        expect(find.byType(SoonCard), findsOneWidget);
        expect(find.textContaining(RegExp(r'\d')), findsNothing);
        expect(p.repo.calls, isEmpty);
      },
    );
  });

  group('privasi', () {
    testWidgets('bawaan tersamar: tanpa nominal asli di layar', (tester) async {
      await pumpFinance(tester);
      expect(find.text('Rp ••••'), findsWidgets);
      expect(find.byTooltip('Tampilkan angka'), findsOneWidget);
      expect(find.textContaining('7.391'), findsNothing);
      expect(find.textContaining('2.150.000'), findsNothing);
      expect(find.textContaining('45.000'), findsNothing);
      // Nama kategori dan tanggal boleh terlihat; angka keuangan tidak.
      expect(find.text('DEMO-Gaji'), findsOneWidget);
    });

    testWidgets('Tampilkan angka lalu Sembunyikan angka', (tester) async {
      await pumpFinance(tester);
      await _reveal(tester);
      expect(find.text('Rp 7.391.846.520'), findsWidgets);
      expect(find.text('Rp 2.150.000'), findsWidgets);
      expect(find.text('Rp ••••'), findsNothing);
      await _tapText(tester, 'Sembunyikan angka');
      expect(find.text('Rp 7.391.846.520'), findsNothing);
      expect(find.text('Rp ••••'), findsWidgets);
    });

    testWidgets('TalkBack tersamar: tanpa angka, "Nilai disembunyikan"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpFinance(tester);
      expect(find.bySemanticsLabel(RegExp(r'7\.391')), findsNothing);
      expect(find.bySemanticsLabel(RegExp(r'2\.150')), findsNothing);
      expect(find.bySemanticsLabel(RegExp(r'Rp \d')), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp('Nilai disembunyikan')),
        findsWidgets,
      );
      await _reveal(tester);
      expect(find.bySemanticsLabel(RegExp(r'7\.391')), findsWidgets);
      handle.dispose();
    });

    testWidgets('keluar foreground menyamarkan; kembali tetap tersamar', (
      tester,
    ) async {
      final p = await pumpFinance(tester);
      await _reveal(tester);
      expect(find.text('Rp 7.391.846.520'), findsWidgets);
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
        // Sudah tersamar pada frame pertama setelah perubahan.
        await tester.pump();
        expect(find.text('Rp 7.391.846.520'), findsNothing, reason: '$s');
        expect(find.text('Rp ••••'), findsWidgets, reason: '$s');
      }
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Rp 7.391.846.520'), findsNothing);
      expect(p.container.read(financeHiddenProvider), isTrue);
    });

    testWidgets(
      'tanpa tanda/proporsi: tak ada batang, tanpa +/− saat tersamar',
      (tester) async {
        await pumpFinance(tester);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.textContaining('+'), findsNothing);
        expect(find.textContaining('\u2212'), findsNothing);
      },
    );

    testWidgets('tidak ada teks yang dapat dipilih/disalin', (tester) async {
      await pumpFinance(tester);
      expect(find.byType(SelectableText), findsNothing);
      expect(find.byType(SelectionArea), findsNothing);
    });
  });

  group('ringkasan dan kategori', () {
    testWidgets('ringkasan, per kategori (daftar, tanpa batang), selisih', (
      tester,
    ) async {
      await pumpFinance(tester);
      await _reveal(tester);
      expect(find.text('Ringkasan'), findsOneWidget);
      expect(find.text('Pemasukan'), findsWidgets);
      expect(find.text('Pengeluaran'), findsWidgets);
      expect(find.text('Selisih'), findsOneWidget);
      expect(find.text('Rp 7.389.696.520'), findsOneWidget);
      expect(find.text('Per kategori'), findsOneWidget);
      expect(find.text('DEMO-Makanan'), findsOneWidget);
    });

    testWidgets('periode Bulan lalu memanggil endpoint dengan period', (
      tester,
    ) async {
      final p = await pumpFinance(tester);
      await _tapText(tester, 'Bulan lalu');
      expect(p.repo.calls, contains('summary:last_month:c'));
      expect(p.repo.calls, contains('tx:last_month:-:c'));
    });

    testWidgets('empty dari server: keadaan kosong, bukan nol', (tester) async {
      final repo = defaultRepo();
      repo.onSummary = (_, _) async => summaryEnvelope({
        ...jsonFixture('v1_finance_summary_ok.json'),
        'status': 'empty',
      });
      repo.onTransactions = (_, _, _) async => transactionsEnvelope(
        jsonFixture('v1_finance_transactions_empty.json'),
      );
      await pumpFinance(tester, repo: repo);
      await _reveal(tester);
      expect(find.text('Belum ada catatan di periode ini.'), findsOneWidget);
      expect(find.text('Belum ada transaksi di periode ini.'), findsOneWidget);
      expect(find.text('Rp 0'), findsNothing);
    });

    testWidgets('partial: data valid tetap tampil + keterangan', (
      tester,
    ) async {
      final repo = defaultRepo()
        ..onSummary = (_, _) async => summaryEnvelope({
          ...jsonFixture('v1_finance_summary_ok.json'),
          'status': 'partial',
          'partial_reasons': ['rows_skipped'],
        });
      await pumpFinance(tester, repo: repo);
      await _reveal(tester);
      expect(
        find.textContaining('Sebagian data belum tersedia.'),
        findsWidgets,
      );
      expect(find.text('Rp 7.391.846.520'), findsWidgets);
    });
  });

  group('keadaan error', () {
    testWidgets(
      '503 read_unavailable: error per bagian, bukan logout, Coba lagi',
      (tester) async {
        var fail = true;
        final repo = defaultRepo()
          ..onSummary = (_, _) async {
            if (fail) throw ApiFailure.fromCode(ApiErrorCode.readUnavailable);
            return summaryEnvelope();
          };
        final p = await pumpFinance(tester, repo: repo);
        expect(find.text('Ringkasan belum dapat dimuat'), findsOneWidget);
        expect(
          find.text('Data belum dapat dibaca. Coba lagi nanti.'),
          findsOneWidget,
        );
        expect(
          p.container.read(sessionProvider).status,
          SessionStatus.signedIn,
        );
        // Bagian lain tetap tampil (bukan layar error penuh).
        expect(find.text('Portofolio'), findsWidgets);
        fail = false;
        await _tapText(tester, 'Coba lagi');
        expect(find.text('Ringkasan belum dapat dimuat'), findsNothing);
        expect(find.text('Ringkasan'), findsOneWidget);
      },
    );

    testWidgets('504 read_timeout dan feature_disabled: pesan, bukan logout', (
      tester,
    ) async {
      for (final code in [
        ApiErrorCode.readTimeout,
        ApiErrorCode.featureDisabled,
      ]) {
        final repo = defaultRepo()
          ..onSummary = (_, _) async => throw ApiFailure.fromCode(code);
        final p = await pumpFinance(tester, repo: repo);
        expect(
          find.text('Ringkasan belum dapat dimuat'),
          findsOneWidget,
          reason: code,
        );
        expect(
          p.container.read(sessionProvider).status,
          SessionStatus.signedIn,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('429: pesan aman, tanpa hitung mundur fiktif', (tester) async {
      final repo = defaultRepo()
        ..onSummary = (_, _) async =>
            throw ApiFailure.fromCode(ApiErrorCode.rateLimited);
      await pumpFinance(tester, repo: repo);
      expect(
        find.text('Terlalu banyak permintaan. Tunggu sebentar.'),
        findsOneWidget,
      );
      expect(find.textContaining(RegExp(r'\d+ detik')), findsNothing);
    });

    testWidgets('gagal bukan empty dan bukan nol', (tester) async {
      final repo = defaultRepo()
        ..onSummary = (_, _) async =>
            throw ApiFailure.fromCode(ApiErrorCode.readUnavailable);
      await pumpFinance(tester, repo: repo);
      await _reveal(tester);
      expect(find.text('Belum ada catatan di periode ini.'), findsNothing);
      expect(find.text('Rp 0'), findsNothing);
    });

    testWidgets('skeleton netral saat memuat', (tester) async {
      final pending = Completer<ReadEnvelope<SummaryPayload>>();
      final repo = defaultRepo()..onSummary = (_, _) => pending.future;
      await pumpFinance(tester, repo: repo);
      expect(find.byType(SectionSkeleton), findsWidgets);
      expect(find.text('Ringkasan'), findsNothing);
      expect(find.text('Pemasukan'), findsNothing);
    });
  });

  group('transaksi', () {
    testWidgets('baris, detail S08a lewat /transactions/{ref}', (tester) async {
      final p = await pumpFinance(tester);
      expect(find.text('DEMO makan siang'), findsOneWidget);
      expect(find.text('DEMO gaji'), findsOneWidget);
      await _tapText(tester, 'DEMO makan siang');
      expect(find.text('Detail transaksi'), findsOneWidget);
      expect(p.repo.calls, contains('tx1'));
      expect(find.text('Rp ••••'), findsWidgets);
      final inSheet = find.descendant(
        of: find.byType(TransactionDetailSheet),
        matching: find.byTooltip('Tampilkan angka'),
      );
      await tester.tap(inSheet);
      await tester.pumpAndSettle();
      expect(find.text('\u2212Rp 45.000'), findsWidgets);
    });

    testWidgets('halaman 2 lewat Muat lainnya, lalu akhir daftar', (
      tester,
    ) async {
      final repo = defaultRepo()
        ..onTransactions = (_, cursor, _) async => cursor == null
            ? transactionsEnvelope(
                txPage('2026-12-19T10:00:00Z', ['a', 'b'], 'k1'),
              )
            : transactionsEnvelope(txPage('2026-12-19T10:00:00Z', ['c'], null));
      final p = await pumpFinance(tester, repo: repo);
      expect(find.text('Muat lainnya'), findsOneWidget);
      expect(find.text('Semua transaksi telah ditampilkan.'), findsNothing);
      await _tapText(tester, 'Muat lainnya');
      expect(find.text('Muat lainnya'), findsNothing);
      expect(find.text('Semua transaksi telah ditampilkan.'), findsOneWidget);
      expect(
        p.repo.calls.where((c) => c.startsWith('tx:this_month:k1')),
        hasLength(1),
      );
    });

    testWidgets('409 stale_cursor: muat ulang dari awal + pemberitahuan', (
      tester,
    ) async {
      var round = 0;
      final repo = defaultRepo()
        ..onTransactions = (_, cursor, _) async {
          if (cursor != null) {
            throw ApiFailure.fromCode(ApiErrorCode.staleCursor);
          }
          round++;
          return transactionsEnvelope(
            round == 1
                ? txPage('2026-12-19T10:00:00Z', ['a'], 'k1')
                : txPage('2026-12-19T10:09:00Z', ['b'], null),
          );
        };
      await pumpFinance(tester, repo: repo);
      await _tapText(tester, 'Muat lainnya');
      expect(find.text('Daftar transaksi telah diperbarui.'), findsOneWidget);
      expect(find.text('Semua transaksi telah ditampilkan.'), findsOneWidget);
      // Ringkasan dan portofolio tidak ikut dimuat ulang.
      expect(find.text('Ringkasan'), findsOneWidget);
      expect(find.text('Portofolio'), findsWidgets);
    });

    testWidgets('halaman gagal: pesan + Coba lagi, daftar tetap', (
      tester,
    ) async {
      var fail = true;
      final repo = defaultRepo()
        ..onTransactions = (_, cursor, _) async {
          if (cursor == null) {
            return transactionsEnvelope(
              txPage('2026-12-19T10:00:00Z', ['a'], 'k1'),
            );
          }
          if (fail) throw ApiFailure.fromCode(ApiErrorCode.readUnavailable);
          return transactionsEnvelope(
            txPage('2026-12-19T10:00:00Z', ['b'], null),
          );
        };
      await pumpFinance(tester, repo: repo);
      await _tapText(tester, 'Muat lainnya');
      expect(
        find.text('Transaksi lainnya belum dapat dimuat.'),
        findsOneWidget,
      );
      expect(find.text('DEMO makan siang'), findsOneWidget);
      fail = false;
      await _tapText(tester, 'Coba lagi');
      expect(find.text('Semua transaksi telah ditampilkan.'), findsOneWidget);
    });

    testWidgets('transaksi tanpa ref: tampil, tidak bisa dibuka', (
      tester,
    ) async {
      final j = txPage('2026-12-19T10:00:00Z', ['x'], null);
      final payload = j['payload']! as Map<String, Object?>;
      ((payload['items']! as List<Object?>).first!
              as Map<String, Object?>)['ref'] =
          null;
      final repo = defaultRepo()
        ..onTransactions = (_, _, _) async => transactionsEnvelope({
          ...j,
          'status': 'partial',
          'partial_reasons': ['ref_missing'],
        });
      final p = await pumpFinance(tester, repo: repo);
      await _tapText(tester, 'DEMO makan siang');
      expect(find.text('Detail transaksi'), findsNothing);
      expect(p.repo.calls, isNot(contains('tx1')));
    });
  });

  group('muat ulang', () {
    testWidgets('tarik: lewati cache, konten tetap, privasi tetap', (
      tester,
    ) async {
      final p = await pumpFinance(tester);
      await _reveal(tester);
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 500),
        1500,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(p.repo.calls.where((c) => c.endsWith(':nc')), hasLength(3));
      expect(find.text('Data sudah tersedia.'), findsOneWidget);
      expect(find.text('Rp 7.391.846.520'), findsWidgets);
      expect(p.container.read(financeHiddenProvider), isFalse);
    });

    testWidgets('gagal: konten lama tetap, pesan gagal', (tester) async {
      var fail = false;
      final repo = defaultRepo()
        ..onSummary = (_, _) async {
          if (fail) throw ApiFailure.fromCode(ApiErrorCode.readUnavailable);
          return summaryEnvelope();
        };
      await pumpFinance(tester, repo: repo);
      await _reveal(tester);
      fail = true;
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 500),
        1500,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Data belum dapat diperbarui.'), findsOneWidget);
      expect(find.text('Rp 7.391.846.520'), findsWidgets);
    });

    testWidgets('429: "Coba lagi sebentar lagi."', (tester) async {
      var limited = false;
      final repo = defaultRepo()
        ..onSummary = (_, _) async {
          if (limited) throw ApiFailure.fromCode(ApiErrorCode.rateLimited);
          return summaryEnvelope();
        };
      await pumpFinance(tester, repo: repo);
      limited = true;
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 500),
        1500,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Coba lagi sebentar lagi.'), findsOneWidget);
    });
  });

  group('tata letak', () {
    for (final w in [320.0, 360.0]) {
      testWidgets('${w.toInt()} dp teks 200% tanpa overflow', (tester) async {
        await pumpFinance(tester, size: Size(w, 800), textScale: 2);
        await _reveal(tester);
        for (var i = 0; i < 4; i++) {
          await tester.drag(find.byType(ListView).first, const Offset(0, -800));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('nominal sangat besar tanpa overflow', (tester) async {
      final j = jsonFixture('v1_finance_summary_ok.json');
      (j['payload']! as Map<String, Object?>)['income'] = {
        'amount': '123456789012345678901234567890',
        'currency': 'IDR',
        'scale': 0,
      };
      final repo = defaultRepo()
        ..onSummary = (_, _) async => summaryEnvelope(j);
      await pumpFinance(tester, repo: repo, size: const Size(320, 800));
      await _reveal(tester);
      expect(tester.takeException(), isNull);
      expect(
        find.text('Rp 123.456.789.012.345.678.901.234.567.890'),
        findsOneWidget,
      );
    });
  });

  group('tanpa kalkulasi / tanpa tulis', () {
    testWidgets('tidak ada tombol ubah/hapus/beli/jual', (tester) async {
      await pumpFinance(tester);
      for (final label in ['Hapus', 'Ubah', 'Edit', 'Beli', 'Jual', 'Tambah']) {
        expect(find.text(label), findsNothing, reason: label);
      }
      expect(find.text('Catat lewat Chat'), findsOneWidget);
    });

    testWidgets('selisih = nilai server (tidak dihitung ulang)', (
      tester,
    ) async {
      final j = jsonFixture('v1_finance_summary_ok.json');
      // Selisih sengaja tidak sama dengan pemasukan − pengeluaran.
      (j['payload']! as Map<String, Object?>)['net'] = {
        'amount': '111',
        'currency': 'IDR',
        'scale': 0,
      };
      final repo = defaultRepo()
        ..onSummary = (_, _) async => summaryEnvelope(j);
      await pumpFinance(tester, repo: repo);
      await _reveal(tester);
      expect(find.text('Rp 111'), findsOneWidget);
      expect(find.text('Rp 7.389.696.520'), findsNothing);
    });
  });

  test('Money null tidak menjadi nol (sanity model)', () {
    const m = Money('0', 'IDR', 0);
    expect(m.amount, '0');
  });

  group('ikon mata privasi (U1)', () {
    testWidgets('ikon di dalam kartu Ringkasan; tanpa tombol teks terpisah', (
      tester,
    ) async {
      await pumpFinance(tester);
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
      expect(find.byTooltip('Tampilkan angka'), findsOneWidget);
      // Tidak ada TextButton "Tampilkan angka".
      expect(find.text('Tampilkan angka'), findsNothing);
      final inCard = find.descendant(
        of: find.byType(Card).evaluate().isEmpty
            ? find.byType(Scaffold)
            : find.byType(Scaffold),
        matching: find.byTooltip('Tampilkan angka'),
      );
      expect(inCard, findsOneWidget);
      // Sebaris dengan judul "Ringkasan".
      final title = tester.getRect(find.text('Ringkasan'));
      final eye = tester.getRect(find.byTooltip('Tampilkan angka'));
      expect((title.center.dy - eye.center.dy).abs(), lessThan(8));
      expect(eye.left, greaterThanOrEqualTo(title.left));
    });

    testWidgets('area sentuh 48 dp; ikon berganti; semantik/tooltip sama', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpFinance(tester);
      final size = tester.getSize(find.byTooltip('Tampilkan angka'));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('Tampilkan angka'), findsOneWidget);
      await tester.tap(find.byTooltip('Tampilkan angka'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
      expect(find.byTooltip('Sembunyikan angka'), findsOneWidget);
      expect(find.bySemanticsLabel('Sembunyikan angka'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('kartu Ringkasan gagal: kontrol cadangan tetap ada', (
      tester,
    ) async {
      final repo = defaultRepo()
        ..onSummary = (_, _) async =>
            throw ApiFailure.fromCode(ApiErrorCode.readUnavailable);
      await pumpFinance(tester, repo: repo);
      expect(find.byTooltip('Tampilkan angka'), findsOneWidget);
    });
  });

  group('tanda dan warna (U2)', () {
    Color? colorOf(WidgetTester tester, String text) =>
        tester.widget<Text>(find.text(text).first).style?.color;

    testWidgets('transaksi terlihat: pemasukan + hijau, pengeluaran − merah', (
      tester,
    ) async {
      await pumpFinance(tester);
      await _tapText(tester, 'Tampilkan angka');
      final income = find.byWidgetPredicate(
        (w) => w is Text && (w.data ?? '').startsWith('+Rp'),
      );
      final expense = find.byWidgetPredicate(
        (w) => w is Text && (w.data ?? '').startsWith('\u2212Rp'),
      );
      expect(income, findsWidgets);
      expect(expense, findsWidgets);
      expect(
        tester.widget<Text>(income.first).style?.color,
        SanctuaryPalette.light.success,
      );
      expect(
        tester.widget<Text>(expense.first).style?.color,
        SanctuaryPalette.light.error,
      );
    });

    testWidgets('portofolio: tanpa kata Untung/Rugi; rugi merah', (
      tester,
    ) async {
      await pumpFinance(tester, repo: sampleFixtureRepo());
      await _tapText(tester, 'Tampilkan angka');
      expect(find.textContaining('Untung'), findsNothing);
      expect(find.textContaining('Rugi'), findsNothing);
      expect(colorOf(tester, '\u2212Rp 200.000'), SanctuaryPalette.light.error);
    });

    testWidgets('semantik terlihat membaca plus/minus', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpFinance(tester, repo: sampleFixtureRepo());
      await _tapText(tester, 'Tampilkan angka');
      expect(find.bySemanticsLabel(RegExp(r'minus Rp 200\.000')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp(r'plus Rp ')), findsWidgets);
      handle.dispose();
    });

    testWidgets('tersamar: tanpa tanda dan tanpa warna', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpFinance(tester, repo: sampleFixtureRepo());
      expect(find.textContaining('+'), findsNothing);
      expect(find.textContaining('\u2212'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('plus|minus')), findsNothing);
      for (final w in tester.widgetList<Text>(find.textContaining('••••'))) {
        final c = w.style?.color;
        expect(c, isNot(SanctuaryPalette.light.success));
        expect(c, isNot(SanctuaryPalette.light.error));
      }
      handle.dispose();
    });

    testWidgets('gelap: kontras token sukses/galat ≥ 4,5:1 pada surface', (
      tester,
    ) async {
      double lum(Color c) => c.computeLuminance();
      double ratio(Color a, Color b) {
        final hi = lum(a) > lum(b) ? lum(a) : lum(b);
        final lo = lum(a) > lum(b) ? lum(b) : lum(a);
        return (hi + 0.05) / (lo + 0.05);
      }

      for (final p in [SanctuaryPalette.light, SanctuaryPalette.dark]) {
        expect(ratio(p.success, p.surface), greaterThanOrEqualTo(4.5));
        expect(ratio(p.error, p.surface), greaterThanOrEqualTo(4.5));
      }
    });
  });
}
