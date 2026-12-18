// app-v0.2.0 Fase 2: D3 salin/pilih teks lewat menu tahan pesan (R3) dan
// D4 posisi baca + pill "Pesan baru". Data sintetis saja.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/theme/app_theme.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';
import 'package:hyera_app/features/chat/presentation/chat_screen.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';
import 'package:hyera_app/features/chat/presentation/message_actions.dart';

import 'helpers/test_overrides.dart';

/// Menangkap `Clipboard.setData` tanpa platform sungguhan.
List<String> _mockClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copied;
}

Future<TestBackend> _open(
  WidgetTester tester, {
  MockScenario history = MockScenario.normal,
  PollPolicy policy = const PollPolicy(
    initialDelay: Duration.zero,
    maxDelay: Duration.zero,
    maxAttempts: 6,
  ),
}) async {
  final backend = TestBackend(
    now: () => DateTime.utc(2026, 12, 9, 10),
    policy: policy,
  );
  await tester.runAsync(backend.signIn);
  backend.scenario = history;
  await tester.pumpWidget(
    ProviderScope(overrides: backend.overrides, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(NavKeys.chat));
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
  });
  return backend;
}

Future<void> _send(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await tester.tap(find.byTooltip('Kirim'));
}

ScrollPosition _pos(WidgetTester tester) =>
    tester.widget<ListView>(find.byType(ListView)).controller!.position;

void main() {
  group('D3: menu tahan pesan', () {
    testWidgets('SelectionArea diganti menu (R3)', (tester) async {
      await _open(tester);
      await _send(tester, 'Halo');
      await tester.pumpAndSettle();
      expect(find.byType(SelectionArea), findsNothing);
    });

    testWidgets('pesan user: Salin teks → papan klip identik + "Disalin"', (
      tester,
    ) async {
      final copied = _mockClipboard(tester);
      await _open(tester);
      const text = 'Catat https://contoh.example/a?b=1 [Laporan.pdf, hlm 3]';
      await _send(tester, text);
      await tester.pumpAndSettle();

      await tester.longPress(find.text(text));
      await tester.pumpAndSettle();
      expect(find.text(MessageActionCopy.copy), findsOneWidget);
      expect(find.text(MessageActionCopy.select), findsOneWidget);
      // D6 (Balas) belum di app-v0.2.0.
      expect(find.text('Balas'), findsNothing);

      await tester.tap(find.text(MessageActionCopy.copy));
      await tester.pumpAndSettle();
      expect(copied, [text]);
      expect(find.text(MessageActionCopy.copied), findsOneWidget);
      expect(find.text(MessageActionCopy.select), findsNothing);
    });

    testWidgets('jawaban HYERA: Salin menyalin teks asli lengkap', (
      tester,
    ) async {
      final copied = _mockClipboard(tester);
      await _open(tester);
      await _send(tester, 'Halo');
      await tester.pumpAndSettle();
      final reply = ProviderScope.containerOf(
        tester.element(find.byType(ChatScreen)),
      ).read(chatControllerProvider).single.replyText!;

      await tester.longPress(find.byType(AssistantMessage));
      await tester.pumpAndSettle();
      await tester.tap(find.text(MessageActionCopy.copy));
      await tester.pumpAndSettle();
      expect(copied, [reply]);
    });

    testWidgets('tautan berlabel: yang disalin teks mentah, bukan label', (
      tester,
    ) async {
      final copied = _mockClipboard(tester);
      const raw = 'Buka Laporan Kas (https://drive.google.com/file/d/abc123)';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: MessageActions(
              text: raw,
              child: AssistantMessage(text: raw),
            ),
          ),
        ),
      );
      // Yang tampil label (F-APP-21), URL tidak terlihat.
      expect(find.textContaining('drive.google.com'), findsNothing);
      await tester.longPress(find.byType(AssistantMessage));
      await tester.pumpAndSettle();
      await tester.tap(find.text(MessageActionCopy.copy));
      await tester.pumpAndSettle();
      expect(copied, [raw]);
    });

    testWidgets(
      'Pilih teks → tampilan penuh yang bisa dipilih, Tutup kembali',
      (tester) async {
        await _open(tester);
        final long = List.generate(40, (i) => 'Kalimat sintetis $i.').join(' ');
        await _send(tester, long);
        await tester.pumpAndSettle();
        // Bubble panjang lebih tinggi dari viewport uji: tahan di bagian
        // bawahnya yang terlihat.
        await tester.longPressAt(
          tester.getBottomRight(find.byType(UserBubble)) - const Offset(24, 24),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(MessageActionCopy.select));
        await tester.pumpAndSettle();
        expect(find.byType(SelectTextPage), findsOneWidget);
        expect(find.text(MessageActionCopy.selectTitle), findsOneWidget);
        final selectable = tester.widget<SelectableText>(
          find.byType(SelectableText),
        );
        expect(selectable.data, long);
        final close = tester.getSize(find.byTooltip(MessageActionCopy.close));
        expect(close.width, greaterThanOrEqualTo(48));
        expect(close.height, greaterThanOrEqualTo(48));
        await tester.tap(find.byTooltip(MessageActionCopy.close));
        await tester.pumpAndSettle();
        expect(find.byType(SelectTextPage), findsNothing);
        expect(find.byType(ChatScreen), findsOneWidget);
      },
    );

    testWidgets('pesan sending tidak membuka menu', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: MessageActions(
              text: 'halo',
              enabled: false,
              child: UserBubble(text: 'halo'),
            ),
          ),
        ),
      );
      await tester.longPress(find.text('halo'));
      await tester.pumpAndSettle();
      expect(find.text(MessageActionCopy.copy), findsNothing);
    });

    testWidgets('kartu konfirmasi tidak membuka menu', (tester) async {
      final backend = await _open(tester);
      backend.scenario = MockScenario.needsConfirmation;
      await _send(tester, 'catat pengeluaran contoh');
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi'), findsOneWidget);
      await tester.longPress(find.text('Konfirmasi'));
      await tester.pumpAndSettle();
      expect(find.text(MessageActionCopy.copy), findsNothing);
    });

    testWidgets('TalkBack: aksi kustom "Salin teks" di node pesan', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final copied = _mockClipboard(tester);
      await _open(tester);
      await _send(tester, 'Halo');
      await tester.pumpAndSettle();
      final id = CustomSemanticsAction.getIdentifier(
        const CustomSemanticsAction(label: MessageActionCopy.copy),
      );
      Finder node(Type t) => find
          .descendant(of: find.byType(t), matching: find.byType(Semantics))
          .first;
      for (final t in [UserBubble, AssistantMessage]) {
        final data = tester.getSemantics(node(t)).getSemanticsData();
        expect(data.customSemanticsActionIds, contains(id));
      }
      final user = tester.getSemantics(node(UserBubble));
      user.owner!.performAction(user.id, SemanticsAction.customAction, id);
      await tester.pumpAndSettle();
      expect(copied, ['Halo']);
      expect(find.text(MessageActionCopy.copied), findsOneWidget);
      handle.dispose();
    });
  });

  group('D4: posisi baca', () {
    // Jawaban datang ±3 dtk setelah kirim (queued → running → succeeded).
    const slowPoll = PollPolicy(
      initialDelay: Duration(seconds: 1),
      maxDelay: Duration(seconds: 1),
      maxAttempts: 20,
    );

    ScrollToLatestButton latest(WidgetTester tester) =>
        tester.widget<ScrollToLatestButton>(find.byType(ScrollToLatestButton));
    final latestKey = find.byKey(const ValueKey('scroll-to-latest'));

    Future<void> scrollUp(WidgetTester tester) async {
      await tester.drag(find.byType(ListView), const Offset(0, 500));
      await tester.pump();
    }

    testWidgets('pengguna di atas: jawaban datang → posisi tetap + pill', (
      tester,
    ) async {
      await _open(tester, history: MockScenario.longHistory, policy: slowPoll);
      await _send(tester, 'Halo');
      await tester.pump();
      await tester.pump();
      expect(_pos(tester).pixels, _pos(tester).maxScrollExtent);

      await scrollUp(tester);
      final before = _pos(tester).pixels;
      expect(_pos(tester).maxScrollExtent - before, greaterThan(160));
      expect(latest(tester).unseen, 0);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ChatScreen)),
      );
      expect(container.read(chatControllerProvider).last.replyText, isNotNull);
      // Jawaban sudah datang tetapi posisi baca tidak bergeser.
      expect(_pos(tester).pixels, before);
      // W3: tombol memuat badge jumlah jawaban baru.
      expect(latest(tester).visible, isTrue);
      expect(latest(tester).unseen, 1);

      await tester.tap(latestKey);
      await tester.pumpAndSettle();
      expect(_pos(tester).pixels, _pos(tester).maxScrollExtent);
      expect(latest(tester).visible, isFalse);
      expect(latest(tester).unseen, 0);
      expect(find.textContaining('balasan demo'), findsOneWidget);
    });

    testWidgets('badge hilang saat pengguna sendiri menggulir ke dasar', (
      tester,
    ) async {
      await _open(tester, history: MockScenario.longHistory, policy: slowPoll);
      await _send(tester, 'Halo');
      await tester.pump();
      await scrollUp(tester);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(latest(tester).unseen, 1);

      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(latest(tester).visible, isFalse);
      expect(latest(tester).unseen, 0);
    });

    testWidgets(
      'pengguna di dasar: jawaban datang → ikut ke dasar, tanpa pill',
      (tester) async {
        await _open(
          tester,
          history: MockScenario.longHistory,
          policy: slowPoll,
        );
        await _send(tester, 'Halo');
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.textContaining('balasan demo'), findsOneWidget);
        expect(_pos(tester).pixels, _pos(tester).maxScrollExtent);
        expect(latest(tester).unseen, 0);
      },
    );

    testWidgets('mengirim pesan sendiri saat di atas → selalu ke dasar', (
      tester,
    ) async {
      await _open(tester, history: MockScenario.longHistory);
      await scrollUp(tester);
      expect(
        _pos(tester).maxScrollExtent - _pos(tester).pixels,
        greaterThan(160),
      );
      await _send(tester, 'Halo');
      await tester.pumpAndSettle();
      expect(_pos(tester).pixels, _pos(tester).maxScrollExtent);
      expect(latest(tester).unseen, 0);
    });

    testWidgets('memuat riwayat lama tidak memunculkan pill', (tester) async {
      await _open(tester, history: MockScenario.longHistory);
      final oldest = find.text('Pertanyaan sintetis ke-1');
      for (var i = 0; i < 12 && oldest.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, 800));
        await tester.pumpAndSettle();
        expect(latest(tester).unseen, 0);
      }
      expect(oldest, findsOneWidget);
      expect(latest(tester).unseen, 0);
    });

    testWidgets(
      'tombol W3: target sentuh 48 dp dan diumumkan sebagai live region',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Center(
                child: ScrollToLatestButton(
                  visible: true,
                  unseen: 2,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byType(ScrollToLatestButton)).height,
          greaterThanOrEqualTo(48),
        );
        final data = tester
            .getSemantics(
              find.descendant(
                of: find.byType(ScrollToLatestButton),
                matching: find.byKey(const ValueKey('scroll-to-latest')),
              ),
            )
            .getSemanticsData();
        expect(data.label, NewMessagesCopy.semantics(2));
        expect(data.flagsCollection.isLiveRegion, isTrue);
        expect(data.flagsCollection.isButton, isTrue);
        handle.dispose();
      },
    );
  });
}
