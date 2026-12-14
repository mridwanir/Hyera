import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/app/router.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/backend/repository_providers.dart';
import 'package:hyera_app/core/session/session_controller.dart';
import 'package:hyera_app/core/widgets/app_shell.dart';
import 'package:hyera_app/features/pairing/presentation/qr_scan_screen.dart';

import 'helpers/test_overrides.dart';
import 'helpers/navigation.dart';

Future<void> _pump(WidgetTester tester, TestBackend backend) async {
  await tester.pumpWidget(
    ProviderScope(overrides: backend.overrides, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextField, label);

Future<void> _connect(WidgetTester tester, String code) async {
  await tester.enterText(_field('Kode pairing'), code);
  await tester.pump();
  await tester.tap(find.text('Hubungkan'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tanpa token → layar Pairing, bukan Home', (tester) async {
    await _pump(tester, TestBackend());
    expect(find.text('Hubungkan HP'), findsOneWidget);
    expect(find.textContaining('Selamat '), findsNothing);
    expect(find.byType(SanctuaryNavBar), findsNothing);
  });

  testWidgets('pairing sukses (ketik manual) → Home dengan nama dari me', (
    tester,
  ) async {
    final backend = TestBackend();
    await _pump(tester, backend);
    final code = backend.repo.issuePairingCode();
    await tester.enterText(_field('Nama perangkat'), 'HP Owner');
    await _connect(tester, code.toLowerCase().replaceAll('-', ' '));

    expect(find.textContaining('Selamat '), findsOneWidget);
    expect(find.textContaining('Owner Demo'), findsOneWidget);
    expect(await backend.tokens.readAccessToken(), startsWith('hyr_'));

    // Nama perangkat kini tampil di Pengaturan → Perangkat (bukan di Home).
    await goTo(tester, NavTarget.settings);
    await tester.pumpAndSettle();
    expect(find.text('HP Owner'), findsOneWidget);
  });

  testWidgets('kode salah → pesan kode tidak valid, tetap di Pairing', (
    tester,
  ) async {
    final backend = TestBackend();
    await _pump(tester, backend);
    backend.repo.issuePairingCode('ABCD-2345');
    await _connect(tester, 'ZZZZ-ZZZZ');
    expect(find.text('Kode pairing tidak valid.'), findsOneWidget);
    expect(find.text('Hubungkan HP'), findsOneWidget);
    expect(await backend.tokens.readAccessToken(), isNull);
  });

  testWidgets('rate limit → pesan dengan waktu tunggu', (tester) async {
    final backend = TestBackend();
    await _pump(tester, backend);
    backend.scenario = MockScenario.rateLimited;
    await _connect(tester, 'ABCD-2345');
    expect(find.textContaining('Coba lagi dalam 30 detik'), findsOneWidget);
  });

  testWidgets('kode tidak lengkap → tombol Hubungkan nonaktif', (tester) async {
    await _pump(tester, TestBackend());
    await tester.enterText(_field('Kode pairing'), 'ABC');
    await tester.pump();
    expect(find.text('Kode terdiri dari 8 huruf/angka'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Hubungkan'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('mode demo: Buat kode mengisi kolom dan pairing berhasil', (
    tester,
  ) async {
    await _pump(tester, TestBackend());
    await tester.tap(find.text('Buat kode'));
    await tester.pump();
    await tester.tap(find.text('Hubungkan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Selamat '), findsOneWidget);
  });

  testWidgets('logout → Pairing dengan pesan, perangkat dicabut di server', (
    tester,
  ) async {
    final backend = TestBackend();
    await tester.runAsync(backend.signIn);
    await _pump(tester, backend);
    await goTo(tester, NavTarget.settings);
    await tester.pumpAndSettle();
    expect(find.text('HP Uji'), findsOneWidget);
    expect(find.textContaining('berlaku sampai'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.widgetWithText(OutlinedButton, 'Logout'),
      200,
    );
    await tester.tap(find.widgetWithText(OutlinedButton, 'Logout'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Logout'));
    await tester.pumpAndSettle();

    expect(find.text('Hubungkan HP'), findsOneWidget);
    expect(find.textContaining('sudah dicabut di server'), findsOneWidget);
    expect(backend.repo.activeDeviceCount, 0);
    expect(await backend.tokens.readAccessToken(), isNull);
  });

  testWidgets('logout saat server tak terjangkau → instruksi CLI', (
    tester,
  ) async {
    final backend = TestBackend();
    await tester.runAsync(backend.signIn);
    await _pump(tester, backend);
    await goTo(tester, NavTarget.settings);
    await tester.pumpAndSettle();
    backend.scenario = MockScenario.networkError;
    await tester.scrollUntilVisible(
      find.widgetWithText(OutlinedButton, 'Logout'),
      200,
    );
    await tester.tap(find.widgetWithText(OutlinedButton, 'Logout'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Logout'));
    await tester.pumpAndSettle();

    expect(find.text('Hubungkan HP'), findsOneWidget);
    expect(find.textContaining('python -m gateway revoke'), findsOneWidget);
    expect(await backend.tokens.readAccessToken(), isNull);
  });

  testWidgets('perangkat dicabut di server (401) → kembali ke Pairing', (
    tester,
  ) async {
    final backend = TestBackend();
    final enrolled = (await tester.runAsync(backend.signIn))!;
    await _pump(tester, backend);
    expect(find.textContaining('Selamat '), findsOneWidget);

    backend.repo.revokeDevice(enrolled.deviceId);
    await goTo(tester, NavTarget.settings);
    await tester.pumpAndSettle();
    // Request ber-auth berikutnya (me) menerima 401.
    await tester.tap(find.text('Beranda').last);
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    container.invalidate(meProvider);
    await tester.pumpAndSettle();

    expect(find.text('Hubungkan HP'), findsOneWidget);
    expect(find.textContaining('pairing ulang'), findsOneWidget);
    expect(await backend.tokens.readAccessToken(), isNull);
  });

  testWidgets('server tanpa text_chat → Chat menampilkan belum tersedia', (
    tester,
  ) async {
    final backend = TestBackend(textChat: false);
    await tester.runAsync(backend.signIn);
    await _pump(tester, backend);
    await tester.tap(find.byKey(NavKeys.chat));
    await tester.pumpAndSettle();
    expect(find.text('Chat belum tersedia'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  group('evaluateQrValues', () {
    test('QR pairing HYERA diterima', () {
      expect(
        evaluateQrValues(['hyera-pair:v1:ABCD2345']),
        isA<QrAccepted>().having((q) => q.code, 'code', 'ABCD2345'),
      );
    });
    test('QR situs web ditolak, tidak pernah dibuka', () {
      expect(evaluateQrValues(['https://example.test']), isA<QrRejected>());
    });
    test('tanpa nilai → abaikan', () {
      expect(evaluateQrValues([null, '']), isA<QrNothing>());
    });
    test('campuran: kode valid menang', () {
      expect(
        evaluateQrValues(['https://example.test', 'hyera-pair:v1:ABCD2345']),
        isA<QrAccepted>(),
      );
    });
  });

  group('sessionRedirect', () {
    test('loading → /start', () {
      expect(sessionRedirect(SessionStatus.loading, '/'), '/start');
      expect(sessionRedirect(SessionStatus.loading, '/start'), isNull);
    });
    test('signedOut → /pairing (scan tetap boleh)', () {
      expect(sessionRedirect(SessionStatus.signedOut, '/settings'), '/pairing');
      expect(sessionRedirect(SessionStatus.signedOut, '/pairing/scan'), isNull);
    });
    test('signedIn → Home dari /start dan /pairing', () {
      expect(sessionRedirect(SessionStatus.signedIn, '/pairing'), '/');
      expect(sessionRedirect(SessionStatus.signedIn, '/start'), '/');
      expect(sessionRedirect(SessionStatus.signedIn, '/chat'), isNull);
    });
  });
}
