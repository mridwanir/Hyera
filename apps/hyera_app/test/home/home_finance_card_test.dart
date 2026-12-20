// app-v0.4.1 Fase 2: kartu Keuangan di Home (K1, K4, K5) + F-APP-31 (K6).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/router.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/widgets/hyera_icons.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/finance/application/finance_privacy.dart';
import 'package:hyera_app/features/finance/domain/finance_models.dart';
import 'package:hyera_app/features/home/application/home_finance_privacy.dart';

import '../finance/fake_finance_repository.dart';
import '../finance/finance_harness.dart';

/// Home dengan cache bersama aktif (lapisan mentah ditimpa, bukan
/// `financeRepositoryProvider`).
Future<Pumped> pumpHome(
  WidgetTester tester, {
  FakeFinanceRepository? repo,
  bool financeRead = true,
  bool sample = false,
  Brightness brightness = Brightness.light,
  Size size = const Size(400, 1200),
  double textScale = 1,
}) async {
  final fake = repo ?? defaultRepo();
  final p = await pumpFinanceBackend(
    tester,
    fake,
    financeRead: financeRead,
    sample: sample,
    brightness: brightness,
    size: size,
    textScale: textScale,
  );
  return p;
}

Finder get _eye => find.byTooltip('Tampilkan angka');

Future<void> _tapEye(WidgetTester tester) async {
  await tester.tap(_eye);
  await tester.pumpAndSettle();
}

void main() {
  group('K5: capability', () {
    testWidgets(
      'finance_read=false → kartu tetap "Segera hadir", tanpa request',
      (tester) async {
        final p = await pumpHome(tester, financeRead: false);
        expect(find.text('Keuangan'), findsOneWidget);
        expect(find.text('Ringkasan bulan ini.'), findsOneWidget);
        expect(_eye, findsNothing);
        expect(p.repo.calls, isEmpty);
      },
    );
  });

  group('K1/K2: tersamar bawaan', () {
    testWidgets(
      'Rp •••• dua kali, tanpa request, TalkBack "Nilai disembunyikan"',
      (tester) async {
        final handle = tester.ensureSemantics();
        final p = await pumpHome(tester);
        expect(find.text('Keuangan'), findsOneWidget);
        expect(find.text('Selisih bulan ini'), findsOneWidget);
        expect(find.text('Portofolio'), findsOneWidget);
        expect(find.text('Rp ••••'), findsNWidgets(2));
        expect(
          find.bySemanticsLabel(RegExp('Nilai disembunyikan')),
          findsWidgets,
        );
        expect(find.bySemanticsLabel('Tampilkan angka'), findsOneWidget);
        expect(p.repo.calls, isEmpty);
        handle.dispose();
      },
    );

    testWidgets('Home tidak menampilkan pemasukan/pengeluaran/coverage', (
      tester,
    ) async {
      await pumpHome(tester);
      await _tapEye(tester);
      expect(find.text('Pemasukan'), findsNothing);
      expect(find.text('Pengeluaran'), findsNothing);
      expect(find.textContaining('dari'), findsNothing);
    });
  });

  group('K2/K4: ketuk mata', () {
    testWidgets(
      'memuat paralel; angka server apa adanya; partial berikon info',
      (tester) async {
        final p = await pumpHome(tester);
        await _tapEye(tester);
        expect(p.repo.calls, ['summary:this_month:c', 'pf:c']);
        expect(find.textContaining('7.389.696.520'), findsOneWidget);
        expect(find.textContaining('11.000.000'), findsOneWidget);
        expect(
          find.byIcon(Icons.info_outline),
          findsOneWidget,
        ); // portofolio partial
        expect(find.byTooltip('Sembunyikan angka'), findsOneWidget);
      },
    );

    testWidgets('ketuk lagi menyamarkan; buka ulang memakai cache', (
      tester,
    ) async {
      final p = await pumpHome(tester);
      await _tapEye(tester);
      await tester.tap(find.byTooltip('Sembunyikan angka'));
      await tester.pumpAndSettle();
      expect(find.text('Rp ••••'), findsNWidgets(2));
      expect(find.textContaining('7.389.696.520'), findsNothing);
      await _tapEye(tester);
      expect(p.repo.calls, ['summary:this_month:c', 'pf:c']);
      expect(find.textContaining('7.389.696.520'), findsOneWidget);
    });

    testWidgets('memuat: skeleton, bukan angka; Home tidak diblokir', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final repo = FakeFinanceRepository(
        onSummary: (_, _) => Completer<ReadEnvelope<SummaryPayload>>().future,
        onPortfolio: (_) => Completer<ReadEnvelope<PortfolioPayload>>().future,
      );
      await pumpHome(tester, repo: repo);
      await tester.tap(_eye);
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        find.byKey(const ValueKey('home-finance-skeleton')),
        findsNWidgets(2),
      );
      expect(find.text('Rp ••••'), findsNothing);
      // Home tetap bisa dipakai.
      expect(find.byKey(NavKeys.homeContinue), findsOneWidget);
      handle.dispose();
    });

    testWidgets(
      'gagal satu bagian: "Belum bisa dimuat" + coba lagi, tanpa logout',
      (tester) async {
        var fail = true;
        final repo = FakeFinanceRepository(
          onSummary: (_, _) async => summaryEnvelope(),
          onPortfolio: (_) async => fail
              ? throw ApiFailure.fromCode(ApiErrorCode.readUnavailable)
              : portfolioEnvelope(),
        );
        final p = await pumpHome(tester, repo: repo);
        await _tapEye(tester);
        expect(find.textContaining('7.389.696.520'), findsOneWidget);
        expect(find.textContaining('Belum bisa dimuat'), findsOneWidget);
        expect(p.container.read(routerProvider).state.uri.path, AppRoutes.home);
        fail = false;
        await tester.tap(find.textContaining('Belum bisa dimuat'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Belum bisa dimuat'), findsNothing);
        expect(find.textContaining('11.000.000'), findsOneWidget);
      },
    );

    testWidgets(
      'kosong dari server: "Belum ada catatan bulan ini", bukan Rp 0',
      (tester) async {
        final repo = defaultRepo()
          ..onSummary = (_, _) async => summaryEnvelope({
            ...jsonFixture('v1_finance_summary_ok.json'),
            'status': 'empty',
          });
        await pumpHome(tester, repo: repo);
        await _tapEye(tester);
        expect(find.text('Belum ada catatan bulan ini'), findsOneWidget);
        expect(find.text('Rp 0'), findsNothing);
      },
    );

    testWidgets('nilai portofolio null → "Belum tersedia", bukan Rp 0', (
      tester,
    ) async {
      final j = jsonFixture('v1_finance_portfolio_partial.json');
      final payload = Map<String, Object?>.of(
        j['payload']! as Map<String, Object?>,
      );
      final overview = Map<String, Object?>.of(
        payload['overview']! as Map<String, Object?>,
      );
      final total = Map<String, Object?>.of(
        overview['total']! as Map<String, Object?>,
      )..['value_now'] = null;
      overview['total'] = total;
      payload['overview'] = overview;
      final repo = defaultRepo()
        ..onPortfolio = (_) async =>
            portfolioEnvelope({...j, 'payload': payload});
      await pumpHome(tester, repo: repo);
      await _tapEye(tester);
      expect(find.text('Belum tersedia'), findsOneWidget);
      expect(find.text('Rp 0'), findsNothing);
    });

    testWidgets('selisih negatif: tanda dan warna hanya saat terlihat', (
      tester,
    ) async {
      final j = jsonFixture('v1_finance_summary_ok.json');
      final payload = Map<String, Object?>.of(
        j['payload']! as Map<String, Object?>,
      )..['net'] = {'amount': '-250000', 'currency': 'IDR', 'scale': 0};
      final repo = defaultRepo()
        ..onSummary = (_, _) async =>
            summaryEnvelope({...j, 'payload': payload});
      await pumpHome(tester, repo: repo);
      expect(find.textContaining('250.000'), findsNothing);
      await _tapEye(tester);
      expect(find.textContaining('250.000'), findsOneWidget);
      expect(find.textContaining('−'), findsOneWidget);
    });
  });

  group('K3: Home → Finance', () {
    testWidgets('ketuk kartu membuka Finance tersamar, tanpa request ganda', (
      tester,
    ) async {
      final p = await pumpHome(tester);
      await _tapEye(tester);
      p.repo.calls.clear();
      await tester.tap(find.text('Selisih bulan ini'));
      await tester.pumpAndSettle();
      expect(
        p.container.read(routerProvider).state.uri.path,
        AppRoutes.finance,
      );
      expect(p.container.read(financeHiddenProvider), isTrue);
      expect(p.container.read(homeFinanceHiddenProvider), isTrue);
      expect(p.repo.calls.where((c) => c.startsWith('summary')), isEmpty);
      expect(p.repo.calls.where((c) => c.startsWith('pf')), isEmpty);
      expect(find.textContaining('7.389.696.520'), findsNothing);
    });

    testWidgets('pindah tab lalu kembali: angka tersamar lagi', (tester) async {
      await pumpHome(tester);
      await _tapEye(tester);
      expect(find.textContaining('7.389.696.520'), findsOneWidget);
      await tester.tap(find.byKey(NavKeys.more));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(NavKeys.home));
      await tester.pumpAndSettle();
      expect(find.textContaining('7.389.696.520'), findsNothing);
      expect(find.text('Rp ••••'), findsNWidgets(2));
    });
  });

  group('Mode contoh', () {
    testWidgets('angka fiktif tanpa request ke repository produksi', (
      tester,
    ) async {
      final p = await pumpHome(tester, sample: true);
      expect(find.text('Rp ••••'), findsNWidgets(2));
      await tester.scrollUntilVisible(
        _eye,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await _tapEye(tester);
      expect(find.text('Rp ••••'), findsNothing);
      expect(find.textContaining('Rp'), findsWidgets);
      expect(p.repo.calls, isEmpty);
    });
  });

  group('U1/U2: judul dan nilai tidak pernah pecah di tengah kata/angka', () {
    for (final w in [320.0, 360.0, 411.0]) {
      testWidgets('lebar $w dp: satu baris', (tester) async {
        await pumpHome(tester, size: Size(w, 1200));
        await tester.ensureVisible(find.text('Selisih bulan ini'));
        await tester.pumpAndSettle();
        // Satu baris titleMedium (16 × 1,4 ≈ 22) dan titleLarge (20 × 1,3 = 26).
        expect(tester.getSize(find.text('Keuangan')).height, lessThan(26));
        await _tapEye(tester);
        final net = find.textContaining('7.389.696.520');
        expect(net, findsOneWidget);
        expect(tester.getSize(net).height, lessThan(32));
        final pf = find.textContaining('11.000.000');
        expect(tester.getSize(pf).height, lessThan(26));
        // Kartu tidak melebihi layar.
        expect(tester.getRect(net).right, lessThanOrEqualTo(w));
      });
    }

    testWidgets('ikon dokumen hanya di tata letak satu kolom', (tester) async {
      await pumpHome(tester, size: const Size(411, 1200));
      expect(find.text('Keuangan'), findsOneWidget);
      // Half-lebar (>= 360 dp, teks normal): hanya Planner yang berikon dokumen
      // di barisnya; kartu Keuangan tanpa ikon dokumen.
      final cardIcons = find.descendant(
        of: find.ancestor(
          of: find.text('Selisih bulan ini'),
          matching: find.byType(InkWell),
        ),
        matching: find.byType(HyeraIcon),
      );
      expect(cardIcons, findsNothing);
    });
  });

  group('K6: More (F-APP-31)', () {
    testWidgets('Finance live + Pengaturan bersubjudul tetap', (tester) async {
      await pumpHome(tester);
      await tester.tap(find.byKey(NavKeys.more));
      await tester.pumpAndSettle();
      expect(
        find.text('Pemasukan, pengeluaran, dan portofolio.'),
        findsOneWidget,
      );
      expect(find.text('Akun, perangkat, dan tampilan.'), findsOneWidget);
      // Modul lain tetap "Segera hadir".
      expect(find.text('Segera hadir'), findsNWidgets(3));
    });

    testWidgets('tanpa finance_read: Finance tetap "Segera hadir"', (
      tester,
    ) async {
      await pumpHome(tester, financeRead: false);
      await tester.tap(find.byKey(NavKeys.more));
      await tester.pumpAndSettle();
      expect(
        find.text('Pemasukan, pengeluaran, dan portofolio.'),
        findsNothing,
      );
      expect(find.text('Segera hadir'), findsNWidgets(4));
      expect(find.text('Akun, perangkat, dan tampilan.'), findsOneWidget);
    });

    testWidgets('Mode contoh memakai teks contoh', (tester) async {
      await pumpHome(tester, sample: true);
      await tester.tap(find.byKey(NavKeys.more));
      await tester.pumpAndSettle();
      expect(find.text('Selisih contoh Rp 3.333.000'), findsOneWidget);
      expect(
        find.text('Pemasukan, pengeluaran, dan portofolio.'),
        findsNothing,
      );
    });
  });
}
