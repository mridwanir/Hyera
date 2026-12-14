import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/widgets/hyera_icons.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';

import 'helpers/icons.dart';
import 'helpers/test_overrides.dart';

late DateTime _clock;

Future<TestBackend> _openChat(
  WidgetTester tester, {
  MockScenario scenario = MockScenario.normal,
  PollPolicy? policy,
}) async {
  _clock = DateTime.utc(2026, 12, 7, 10);
  final backend = TestBackend(
    now: () => _clock,
    policy:
        policy ??
        const PollPolicy(
          initialDelay: Duration.zero,
          maxDelay: Duration.zero,
          maxAttempts: 6,
        ),
  );
  backend.scenario = scenario;
  await tester.runAsync(backend.signIn);
  await tester.pumpWidget(
    ProviderScope(overrides: backend.overrides, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(NavKeys.chat));
  await tester.pumpAndSettle();
  // Timer kedaluwarsa kartu dibuang saat pohon widget dilepas.
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
  });
  return backend;
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await tester.tap(find.byTooltip('Kirim'));
}

void main() {
  testWidgets('VQA-13: chat dimatikan (503) → tampilan "Chat belum tersedia"', (
    tester,
  ) async {
    final b = await _openChat(tester);
    b.scenario = MockScenario.chatUnavailable;
    await _type(tester, 'Halo');
    await tester.pumpAndSettle();
    expect(find.text('Chat belum tersedia'), findsOneWidget);
    expect(find.textContaining('Telegram'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('riwayat dimuat saat layar dibuka (30 pesan terakhir)', (
    tester,
  ) async {
    await _openChat(tester, scenario: MockScenario.longHistory);
    expect(find.text('Belum ada pesan'), findsNothing);
    expect(find.textContaining('Jawaban sintetis ke-30'), findsOneWidget);
    // Belum menggulir ke atas: pesan lama belum dimuat.
    expect(find.textContaining('Pertanyaan sintetis ke-1'), findsNothing);
  });

  testWidgets('menggulir ke atas memuat pesan lebih lama', (tester) async {
    await _openChat(tester, scenario: MockScenario.longHistory);
    final list = find.byType(ListView);
    // Entri app-v0.1.5 lebih tinggi (label pengirim, F-APP-18): seret
    // sampai pesan tertua terlihat, dengan batas agar tidak berputar terus.
    final oldest = find.text('Pertanyaan sintetis ke-1');
    for (var i = 0; i < 12 && oldest.evaluate().isEmpty; i++) {
      await tester.drag(list, const Offset(0, 800));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('Pertanyaan sintetis ke-1'), findsWidgets);
  });

  testWidgets('composer terkunci selama job berjalan; Hentikan jujur', (
    tester,
  ) async {
    final b = await _openChat(
      tester,
      scenario: MockScenario.slowJob,
      policy: const PollPolicy(maxAttempts: 50),
    );
    await _type(tester, 'Halo');
    await tester.pump(const Duration(seconds: 3));
    final send = tester.widget<IconButton>(
      find.ancestor(
        of: findHyeraIcon(HyeraIcons.send),
        matching: find.byType(IconButton),
      ),
    );
    expect(send.onPressed, isNull);
    expect(find.text('Hentikan'), findsOneWidget);
    expect(find.text(cancelHonestyText), findsOneWidget);
    expect(b.repo.storedMessageCount, 1);

    await tester.tap(find.text('Hentikan'));
    await tester.pumpAndSettle();
    // app-v0.2.0: mock membatalkan dengan `outcome_unknown: true` (aksi
    // mungkin tetap terjadi) → "Hasil belum pasti", tanpa kirim/tulis ulang.
    expect(find.text(ChatCopy.statusUncertain), findsWidgets);
    expect(find.text(ChatCopy.uncertainBody), findsOneWidget);
    expect(find.text('Kirim ulang'), findsNothing);
    expect(find.text(ChatCopy.rewrite), findsNothing);
    expect(b.repo.storedMessageCount, 1);
  });

  testWidgets(
    'VQA-16: batas polling → "Hasil belum pasti", tanpa kirim ulang',
    (tester) async {
      await _openChat(tester, scenario: MockScenario.slowJob);
      await _type(tester, 'Halo');
      await tester.pumpAndSettle();
      // app-v0.2.0 D2: kartu kuning "Hasil belum pasti" (dulu teks
      // "Status belum diketahui").
      expect(find.text(ChatCopy.statusUncertain), findsWidgets);
      expect(find.text(ChatCopy.uncertainBody), findsOneWidget);
      expect(find.text('Kirim ulang'), findsNothing);
      expect(find.text(ChatCopy.rewrite), findsNothing);
      expect(find.text('Muat ulang riwayat'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
    },
  );

  testWidgets('job_timeout → hasil tidak pasti, tanpa Kirim ulang', (
    tester,
  ) async {
    await _openChat(tester, scenario: MockScenario.jobTimeout);
    await _type(tester, 'Halo');
    await tester.pumpAndSettle();
    // app-v0.2.0 D2: `outcome_unknown` → kartu kuning (dulu
    // `outcomeUnknownText` di kartu merah).
    expect(find.text(ChatCopy.uncertainBody), findsOneWidget);
    expect(find.text(ChatCopy.processFailedTitle), findsNothing);
    expect(find.text('Kirim ulang'), findsNothing);
    expect(find.text(ChatCopy.rewrite), findsNothing);
    expect(find.text(ChatCopy.reloadHistory), findsOneWidget);
  });

  group('VQA-18 kartu konfirmasi', () {
    testWidgets('pratinjau tampil; Ya mengirim pesan biasa; kartu nonaktif', (
      tester,
    ) async {
      final b = await _openChat(
        tester,
        scenario: MockScenario.needsConfirmation,
      );
      await _type(tester, 'catat pengeluaran contoh');
      await tester.pumpAndSettle();
      expect(find.text('Pengeluaran Contoh Rp10.000'), findsOneWidget);
      expect(find.textContaining('Berlaku sampai'), findsOneWidget);

      b.scenario = MockScenario.normal;
      await tester.tap(find.widgetWithText(FilledButton, 'Ya'));
      await tester.pumpAndSettle();
      expect(b.repo.confirmedActionCount, 1);
      expect(find.textContaining('Sudah dicatat'), findsOneWidget);
      expect(find.textContaining('terkirim'), findsOneWidget);
      final yes = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Ya'),
      );
      expect(yes.onPressed, isNull);
    });

    testWidgets('Batal tidak mencatat', (tester) async {
      final b = await _openChat(
        tester,
        scenario: MockScenario.needsConfirmation,
      );
      await _type(tester, 'catat pengeluaran contoh');
      await tester.pumpAndSettle();
      b.scenario = MockScenario.normal;
      await tester.tap(find.widgetWithText(OutlinedButton, 'Batal'));
      await tester.pumpAndSettle();
      expect(b.repo.confirmedActionCount, 0);
      expect(find.textContaining('Tidak ada yang dicatat'), findsOneWidget);
    });

    testWidgets('kedaluwarsa: tombol nonaktif, tidak ada jalan pintas', (
      tester,
    ) async {
      final b = await _openChat(
        tester,
        scenario: MockScenario.confirmationExpired,
      );
      await _type(tester, 'catat pengeluaran contoh');
      await tester.pumpAndSettle();
      expect(find.textContaining('kedaluwarsa'), findsOneWidget);
      final yes = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Ya'),
      );
      expect(yes.onPressed, isNull);
      expect(b.repo.storedMessageCount, 1);
    });
  });
}
