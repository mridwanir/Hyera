// app-v0.2.1: D6 balas pesan tertentu (menu, geser, ReplyPreviewBar, kirim,
// QuotedReply, lompat ke pesan asli, Ya/Batal) + F-APP-23 "Kirim tanpa
// kutipan". Data sintetis saja.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/api/dio_client.dart';
import 'package:hyera_app/core/api/token_store.dart';
import 'package:hyera_app/core/backend/http_hyera_repository.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/core/backend/repository_providers.dart';
import 'package:hyera_app/core/config/app_config.dart';
import 'package:hyera_app/core/session/session_controller.dart';
import 'package:hyera_app/core/widgets/hyera_icons.dart';
import 'package:hyera_app/features/chat/domain/chat_entry.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';
import 'package:hyera_app/features/chat/presentation/chat_screen.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';
import 'package:hyera_app/features/chat/presentation/message_actions.dart';
import 'package:hyera_app/features/chat/presentation/reply_widgets.dart';

import 'helpers/fake_server_adapter.dart';
import 'helpers/icons.dart';
import 'helpers/navigation.dart';
import 'helpers/test_overrides.dart';

const _post = 'POST /api/v1/messages';
const _job = 'GET /api/v1/jobs/job-demo-001';
const _mockReply =
    'Ini balasan demo dari mock (data sintetis). HYERA App belum terhubung '
    'ke backend.';

const _notFoundBody =
    '{"code":"not_found","safe_message":"Data tidak ditemukan.",'
    '"correlation_id":"cor-demo-404","retryable":false}';

Future<TestBackend> _open(
  WidgetTester tester, {
  MockScenario history = MockScenario.normal,
  TestBackend? reuse,
  PollPolicy policy = const PollPolicy(
    initialDelay: Duration.zero,
    maxDelay: Duration.zero,
    maxAttempts: 6,
  ),
}) async {
  final backend =
      reuse ??
      TestBackend(now: () => DateTime.utc(2026, 12, 9, 10), policy: policy);
  if (reuse == null) await tester.runAsync(backend.signIn);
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

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(ChatScreen)));

List<ChatEntry> _entries(WidgetTester tester) =>
    _container(tester).read(chatControllerProvider);

/// Kirim lewat controller tanpa menunggu (polling mock berjalan saat pump).
void _sendDirect(
  WidgetTester tester,
  String text, {
  String? replyToMessageId,
}) => unawaited(
  _container(tester)
      .read(chatControllerProvider.notifier)
      .send(text, replyToMessageId: replyToMessageId),
);

/// Teks [text] di dalam jawaban HYERA (bukan di kutipan).
Finder _inAssistant(String text) => find.descendant(
  of: find.byType(AssistantMessage),
  matching: find.text(text),
);

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
}

Future<void> _send(WidgetTester tester, String text) async {
  await _type(tester, text);
  await tester.tap(find.byTooltip('Kirim'));
  await tester.pumpAndSettle();
}

Future<void> _replyViaMenu(WidgetTester tester, Finder message) async {
  await tester.longPress(message);
  await tester.pumpAndSettle();
  await tester.tap(find.text(ReplyCopy.menuReply));
  await tester.pumpAndSettle();
}

({ProviderContainer container, FakeServerAdapter server}) _httpChat(
  Map<String, Object Function(RequestOptions)> routes, {
  DateTime Function()? now,
}) {
  final server = FakeServerAdapter(routes);
  final tokens = InMemoryTokenStore()..writeAccessToken('hyr_tokenUjiSintetis');
  final dio = buildHyeraDio(
    const AppConfig(apiBaseUrl: 'https://gw.example.test'),
    tokenStore: tokens,
    adapter: server,
  );
  var n = 0;
  final container = ProviderContainer(
    overrides: [
      baseRepositoryProvider.overrideWithValue(HttpHyeraRepository(dio)),
      tokenStoreProvider.overrideWithValue(tokens),
      pollPolicyProvider.overrideWithValue(
        const PollPolicy(
          initialDelay: Duration.zero,
          maxDelay: Duration.zero,
          maxAttempts: 4,
        ),
      ),
      chatClockProvider.overrideWithValue(
        now ?? () => DateTime.utc(2026, 12, 9, 10),
      ),
      clientMessageIdFactoryProvider.overrideWithValue(
        () => 'msg-demo-${(++n).toString().padLeft(3, '0')}',
      ),
    ],
  );
  addTearDown(container.dispose);
  return (container: container, server: server);
}

List<RequestOptions> _posts(FakeServerAdapter s) =>
    s.requests.where((r) => r.method == 'POST').toList();

void main() {
  group('cuplikan', () {
    test('sitasi dan spasi berlebih dibuang', () {
      expect(
        replyExcerpt(
          'Masa garansi   24 bulan [Panduan Contoh.pdf, hlm. 2].\n\n'
          'Rapat Kamis [Catatan Rapat Contoh.md, bagian 3].',
        ),
        'Masa garansi 24 bulan. Rapat Kamis.',
      );
    });

    test('hanya sitasi → teks asli (dirapikan)', () {
      expect(
        replyExcerpt('[Panduan Contoh.pdf, hlm. 2]'),
        '[Panduan Contoh.pdf, hlm. 2]',
      );
    });

    test('teks panjang dipotong dengan ellipsis', () {
      final out = replyExcerpt('a' * 500);
      expect(out.length, replyExcerptMaxLength);
      expect(out.endsWith('…'), isTrue);
    });
  });

  group('entri: canReply dan isReplyTargetMissing', () {
    ChatEntry e({
      ChatEntryStatus status = ChatEntryStatus.done,
      String? assistantMessageId = 'a-1',
      String? replyText = 'Jawaban',
      Confirmation? confirmation,
    }) => ChatEntry(
      clientMessageId: 'c',
      text: 'halo',
      status: status,
      assistantMessageId: assistantMessageId,
      replyText: replyText,
      confirmation: confirmation,
    );

    test('hanya jawaban HYERA selesai dengan id server', () {
      expect(e().canReply, isTrue);
      expect(e(assistantMessageId: null).canReply, isFalse);
      expect(e(replyText: null).canReply, isFalse);
      expect(e(status: ChatEntryStatus.running).canReply, isFalse);
      expect(
        e(
          confirmation: Confirmation(
            summary: 'Catat contoh',
            expiresAt: DateTime.utc(2026, 12, 9, 11),
            actionType: 'finance_write',
          ),
        ).canReply,
        isFalse,
        reason: 'pratinjau konfirmasi dijawab lewat tombol (usul 2)',
      );
    });

    test('404 balasan: bukan untuk jawaban Ya/Batal (usul 1)', () {
      ChatEntry failed({String? answerOf, String? code = 'not_found'}) =>
          ChatEntry(
            clientMessageId: 'c',
            text: 'ya',
            status: ChatEntryStatus.error,
            replyToMessageId: 'a-1',
            answerOf: answerOf,
            errorCode: code,
          );
      expect(failed().isReplyTargetMissing, isTrue);
      expect(failed(answerOf: 'p').isReplyTargetMissing, isFalse);
      expect(
        failed(code: ApiErrorCode.rateLimited).isReplyTargetMissing,
        isFalse,
      );
    });
  });

  group('Fase 1: Balas lewat menu, geser, bar, kirim', () {
    testWidgets('menu → bar kutipan + fokus kotak tulis → kirim membawa id', (
      tester,
    ) async {
      final backend = await _open(tester);
      await _send(tester, 'Halo');
      final assistantId = _entries(tester).single.assistantMessageId!;

      await _replyViaMenu(tester, find.byType(AssistantMessage));
      expect(find.byType(ReplyPreviewBar), findsOneWidget);
      expect(find.text(ReplyCopy.replyingTo), findsOneWidget);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.focusNode!.hasFocus, isTrue);
      expect(
        find.bySemanticsLabel(ReplyCopy.quoteSemantics(_mockReply)),
        findsOneWidget,
      );

      await _send(tester, 'pindahkan yang ini ke besok');
      expect(find.byType(ReplyPreviewBar), findsNothing);
      final sent = _entries(tester).last;
      expect(sent.replyToMessageId, assistantId);
      expect(sent.text, 'pindahkan yang ini ke besok');
      expect(backend.repo.storedMessageCount, 2);
      // Bubble terkirim menampilkan kutipan.
      expect(find.byType(QuotedReply), findsOneWidget);
    });

    testWidgets('tanpa Balas untuk pesan user', (tester) async {
      await _open(tester);
      await _send(tester, 'Halo');
      await tester.longPress(find.text('Halo'));
      await tester.pumpAndSettle();
      expect(find.text(MessageActionCopy.copy), findsOneWidget);
      expect(find.text(ReplyCopy.menuReply), findsNothing);
    });

    testWidgets('tanpa Balas untuk pratinjau konfirmasi (menu & geser)', (
      tester,
    ) async {
      await _open(tester, history: MockScenario.needsConfirmation);
      await _send(tester, 'catat pengeluaran contoh');
      expect(find.byType(ConfirmationCard), findsOneWidget);
      await tester.longPress(find.byType(AssistantMessage));
      await tester.pumpAndSettle();
      expect(find.text(ReplyCopy.menuReply), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsOneWidget);
      await tester.drag(find.byType(AssistantMessage), const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(find.byType(ReplyPreviewBar), findsNothing);
    });

    testWidgets('aksi TalkBack "Balas" hanya di jawaban yang bisa dibalas', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _open(tester);
      await _send(tester, 'Halo');
      const reply = CustomSemanticsAction(label: ReplyCopy.menuReply);
      final replyId = CustomSemanticsAction.getIdentifier(reply);
      Finder node(Type t) => find
          .descendant(of: find.byType(t), matching: find.byType(Semantics))
          .first;
      final hyera = tester.getSemantics(node(AssistantMessage));
      expect(
        hyera.getSemanticsData().customSemanticsActionIds,
        contains(replyId),
      );
      final user = tester.getSemantics(node(UserBubble));
      expect(
        user.getSemanticsData().customSemanticsActionIds ?? const <int>[],
        isNot(contains(replyId)),
      );
      hyera.owner!.performAction(
        hyera.id,
        SemanticsAction.customAction,
        replyId,
      );
      await tester.pumpAndSettle();
      expect(find.byType(ReplyPreviewBar), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('geser kanan ≥ 64 dp → Balas; kurang dari itu tidak', (
      tester,
    ) async {
      await _open(tester);
      await _send(tester, 'Halo');
      await tester.drag(find.byType(AssistantMessage), const Offset(40, 0));
      await tester.pumpAndSettle();
      expect(find.byType(ReplyPreviewBar), findsNothing);

      await tester.drag(find.byType(AssistantMessage), const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(find.byType(ReplyPreviewBar), findsOneWidget);
    });

    testWidgets('geser kiri / miring > 30° tidak membalas', (tester) async {
      await _open(tester);
      await _send(tester, 'Halo');
      await tester.drag(find.byType(AssistantMessage), const Offset(-120, 0));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(AssistantMessage), const Offset(80, 80));
      await tester.pumpAndSettle();
      expect(find.byType(ReplyPreviewBar), findsNothing);
    });

    testWidgets('gulir vertikal tetap jalan di atas jawaban HYERA', (
      tester,
    ) async {
      await _open(tester, history: MockScenario.longHistory);
      final list = find.byType(ListView);
      final position = tester.widget<ListView>(list).controller!.position;
      final before = position.pixels;
      await tester.drag(
        find.byType(AssistantMessage).last,
        const Offset(5, 300),
      );
      await tester.pumpAndSettle();
      expect(position.pixels, lessThan(before));
      expect(find.byType(ReplyPreviewBar), findsNothing);
    });

    testWidgets('✕ membatalkan kutipan, draf tetap; ganti target', (
      tester,
    ) async {
      await _open(tester, history: MockScenario.longHistory);
      final messages = find.byType(AssistantMessage);
      await _replyViaMenu(tester, messages.last);
      final first = _container(tester).read(chatReplyTargetProvider)!;

      await _replyViaMenu(tester, messages.at(messages.evaluate().length - 2));
      final second = _container(tester).read(chatReplyTargetProvider)!;
      expect(second.assistantMessageId, isNot(first.assistantMessageId));
      expect(find.byType(ReplyPreviewBar), findsOneWidget);

      await _type(tester, 'draf belum dikirim');
      final cancel = find.byTooltip(ReplyCopy.replyCancel);
      expect(tester.getSize(cancel).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(cancel).height, greaterThanOrEqualTo(48));
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      expect(find.byType(ReplyPreviewBar), findsNothing);
      expect(find.text('draf belum dikirim'), findsOneWidget);

      await tester.tap(find.byTooltip('Kirim'));
      await tester.pumpAndSettle();
      expect(_entries(tester).last.replyToMessageId, isNull);
    });

    testWidgets('kutipan bertahan saat ke Beranda dan kembali (R8)', (
      tester,
    ) async {
      await _open(tester);
      await _send(tester, 'Halo');
      await _replyViaMenu(tester, find.byType(AssistantMessage));
      await _type(tester, 'draf');
      await goTo(tester, NavTarget.home);
      await goTo(tester, NavTarget.chat);
      expect(find.byType(ReplyPreviewBar), findsOneWidget);
      expect(find.text('draf'), findsOneWidget);
    });

    testWidgets('kutipan hilang saat sesi berakhir', (tester) async {
      await _open(tester);
      await _send(tester, 'Halo');
      await _replyViaMenu(tester, find.byType(AssistantMessage));
      final c = _container(tester);
      expect(c.read(chatReplyTargetProvider), isNotNull);
      await tester.runAsync(() => c.read(sessionProvider.notifier).logout());
      await tester.pumpAndSettle();
      expect(c.read(chatReplyTargetProvider), isNull);
    });

    testWidgets('ada pesan aktif: bar tetap bisa disiapkan, Kirim nonaktif', (
      tester,
    ) async {
      final backend = await _open(
        tester,
        policy: const PollPolicy(maxAttempts: 50),
      );
      await _type(tester, 'Halo');
      await tester.tap(find.byTooltip('Kirim'));
      await tester.pump(const Duration(seconds: 10));
      expect(find.byType(AssistantMessage), findsOneWidget);

      backend.scenario = MockScenario.slowJob;
      await _type(tester, 'Pesan berjalan');
      await tester.tap(find.byTooltip('Kirim'));
      await tester.pump(const Duration(seconds: 3));
      expect(_container(tester).read(chatBusyProvider), isTrue);

      await tester.longPress(find.byType(AssistantMessage));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text(ReplyCopy.menuReply));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ReplyPreviewBar), findsOneWidget);
      await _type(tester, 'yang ini');
      final send = tester.widget<IconButton>(
        find.ancestor(
          of: findHyeraIcon(HyeraIcons.send),
          matching: find.byType(IconButton),
        ),
      );
      expect(send.onPressed, isNull);
      await tester.pump(const Duration(seconds: 205));
      await tester.pumpAndSettle();
    });
  });

  group('Fase 1: kontrak HTTP (adapter palsu)', () {
    test('reply_to_message_id terkirim; text hanya teks user', () async {
      final s = _httpChat({
        _post: (_) => FakeReply(202, fixture('message_accepted.json')),
        _job: (_) => FakeReply(200, fixture('job_succeeded.json')),
      });
      await s.container
          .read(chatControllerProvider.notifier)
          .send('yang ini ke besok', replyToMessageId: 'asst-demo-001');
      final body = _posts(s.server).single.data as Map;
      expect(body['reply_to_message_id'], 'asst-demo-001');
      expect(body['text'], 'yang ini ke besok');
    });

    test('kirim ulang: key dan reply_to_message_id sama', () async {
      var attempt = 0;
      final s = _httpChat({
        _post: (_) => ++attempt == 1
            ? DioExceptionType.connectionError
            : FakeReply(202, fixture('message_accepted.json')),
        _job: (_) => FakeReply(200, fixture('job_succeeded.json')),
      });
      final ctl = s.container.read(chatControllerProvider.notifier);
      await ctl.send('yang ini', replyToMessageId: 'asst-demo-001');
      final e = s.container.read(chatControllerProvider).single;
      expect(e.displayStatus, MessageDisplayStatus.sendFailed);
      await ctl.resend(e.clientMessageId);

      final posts = _posts(s.server);
      expect(posts, hasLength(2));
      for (final r in posts) {
        expect(r.headers['Idempotency-Key'], 'msg-demo-001');
        expect((r.data as Map)['client_message_id'], 'msg-demo-001');
        expect((r.data as Map)['reply_to_message_id'], 'asst-demo-001');
      }
    });

    test(
      '404 → Kirim tanpa kutipan: pesan baru, key baru, tanpa reply',
      () async {
        var attempt = 0;
        final s = _httpChat({
          _post: (_) => ++attempt == 1
              ? const FakeReply(404, _notFoundBody)
              : FakeReply(202, fixture('message_accepted.json')),
          _job: (_) => FakeReply(200, fixture('job_succeeded.json')),
        });
        final ctl = s.container.read(chatControllerProvider.notifier);
        await ctl.send('yang ini', replyToMessageId: 'asst-hilang');
        final failed = s.container.read(chatControllerProvider).single;
        expect(failed.isReplyTargetMissing, isTrue);
        expect(failed.canResend, isFalse);

        await ctl.sendWithoutQuote(failed.clientMessageId);
        final posts = _posts(s.server);
        expect(posts, hasLength(2));
        expect(posts[0].headers['Idempotency-Key'], 'msg-demo-001');
        expect(posts[1].headers['Idempotency-Key'], 'msg-demo-002');
        expect((posts[1].data as Map)['client_message_id'], 'msg-demo-002');
        expect((posts[1].data as Map)['reply_to_message_id'], isNull);
        expect((posts[1].data as Map)['text'], 'yang ini');
        final entries = s.container.read(chatControllerProvider);
        expect(entries, hasLength(1), reason: 'pesan gagal diganti');
        expect(entries.single.clientMessageId, 'msg-demo-002');
        expect(entries.single.replyText, 'Balasan demo sintetis.');
      },
    );

    test('404 jawaban Ya/Batal: tanpa Kirim tanpa kutipan (usul 1)', () async {
      var attempt = 0;
      final s = _httpChat({
        _post: (_) => ++attempt == 1
            ? FakeReply(202, fixture('message_accepted.json'))
            : const FakeReply(404, _notFoundBody),
        _job: (_) =>
            FakeReply(200, fixture('v1_job_awaiting_confirmation.json')),
      }, now: () => DateTime.utc(2026, 12, 7, 10));
      final ctl = s.container.read(chatControllerProvider.notifier);
      await ctl.send('catat pengeluaran contoh');
      final preview = s.container.read(chatControllerProvider).single;
      expect(preview.confirmation, isNotNull);
      await ctl.answerConfirmation(
        preview.clientMessageId,
        ConfirmationAnswer.yes,
      );
      final answer = s.container.read(chatControllerProvider).last;
      expect(answer.text, 'ya');
      expect(answer.errorCode, ApiErrorCode.notFound);
      expect(answer.isReplyTargetMissing, isFalse);
      expect(
        await ctl.sendWithoutQuote(answer.clientMessageId),
        SendResult.empty,
      );
      expect(_posts(s.server), hasLength(2), reason: 'tidak ada "ya" baru');
      // Perilaku app-v0.2.0 tetap: kartu bisa dijawab lagi.
      expect(
        s.container.read(chatControllerProvider).first.confirmationAnswer,
        isNull,
      );
    });
  });

  group('Fase 2: QuotedReply, riwayat, lompat, Ya/Batal, 404', () {
    testWidgets('kutipan tampil di riwayat setelah Chat dibuka ulang', (
      tester,
    ) async {
      final backend = await _open(tester);
      await _send(tester, 'Halo');
      await _replyViaMenu(tester, find.byType(AssistantMessage));
      await _send(tester, 'yang ini ke besok');
      await tester.pumpWidget(const SizedBox());

      await _open(tester, reuse: backend);
      final quoted = _entries(
        tester,
      ).where((e) => e.replyToMessageId != null).single;
      expect(quoted.fromHistory, isTrue);
      expect(find.byType(QuotedReply), findsOneWidget);
      expect(
        find.bySemanticsLabel(ReplyCopy.quoteSemantics(_mockReply)),
        findsOneWidget,
      );
    });

    testWidgets(
      'pesan asli belum dimuat → kutipan generik, tidak bisa diketuk',
      (tester) async {
        await _open(tester, history: MockScenario.longHistory);
        // `msg-seed-001` (jawaban tertua) di luar halaman pertama riwayat.
        _sendDirect(tester, 'soal itu', replyToMessageId: 'msg-seed-001');
        await tester.pumpAndSettle();
        expect(find.text(ReplyCopy.quoteUnavailable), findsOneWidget);
        final q = tester.widget<QuotedReply>(find.byType(QuotedReply));
        expect(q.excerpt, isNull);
      },
    );

    testWidgets('ketuk kutipan → gulir ke pesan asli + sorot', (tester) async {
      await _open(tester, history: MockScenario.longHistory);
      // Jawaban tertua yang dimuat: jauh di atas layar; lompat ke sana tidak
      // boleh terganggu pemuatan riwayat lama.
      final target = _entries(
        tester,
      ).where((e) => e.replyText != null).elementAt(0);
      _sendDirect(
        tester,
        'soal itu',
        replyToMessageId: target.assistantMessageId,
      );
      await tester.pumpAndSettle();
      expect(_inAssistant(target.replyText!), findsNothing);

      await tester.tap(find.byType(QuotedReply));
      // Sorot (1 dtk) muncul setelah gulir selesai.
      var highlighted = false;
      for (var i = 0; i < 60 && !highlighted; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        highlighted = find
            .byType(TweenAnimationBuilder<double>)
            .evaluate()
            .isNotEmpty;
      }
      expect(highlighted, isTrue);
      await tester.pumpAndSettle();
      final original = _inAssistant(target.replyText!);
      expect(original, findsOneWidget);
      final rect = tester.getRect(original);
      final view = tester.getRect(find.byType(ListView));
      expect(rect.top, greaterThanOrEqualTo(view.top));
      expect(rect.bottom, lessThanOrEqualTo(view.bottom));
    });

    testWidgets('sorot tidak dianimasikan saat reduced motion', (tester) async {
      await _open(tester, history: MockScenario.longHistory);
      // Diaktifkan setelah Beranda selesai dimuat: `AnimatedSize` berdurasi 0
      // di kartu status Beranda melempar assertion (temuan F-APP-26, di luar
      // lingkup app-v0.2.1).
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpAndSettle();
      final target = _entries(tester).firstWhere((e) => e.replyText != null);
      _sendDirect(
        tester,
        'soal itu',
        replyToMessageId: target.assistantMessageId,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(QuotedReply));
      await tester.pump();
      await tester.pump();
      expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
      await tester.pumpAndSettle();
      expect(_inAssistant(target.replyText!), findsOneWidget);
    });

    testWidgets('Ya/Batal ikut menampilkan kutipan kecil', (tester) async {
      await _open(tester, history: MockScenario.needsConfirmation);
      await _send(tester, 'catat pengeluaran contoh');
      await tester.tap(find.text('Ya'));
      await tester.pumpAndSettle();
      final answer = _entries(tester).last;
      expect(answer.text, 'ya');
      expect(answer.answerOf, isNotNull);
      expect(find.byType(QuotedReply), findsOneWidget);
      final q = tester.widget<QuotedReply>(find.byType(QuotedReply));
      expect(q.excerpt, isNotNull);
    });

    testWidgets('404: Gagal terkirim + penjelas + Kirim tanpa kutipan', (
      tester,
    ) async {
      final backend = await _open(tester);
      _sendDirect(tester, 'yang ini', replyToMessageId: 'asst-tidak-ada');
      await tester.pumpAndSettle();
      expect(find.text(ChatCopy.statusSendFailed), findsOneWidget);
      expect(find.text(ReplyCopy.replyTargetMissing), findsOneWidget);
      expect(find.text(ChatCopy.resend), findsNothing);
      expect(find.text(ReplyCopy.quoteUnavailable), findsOneWidget);
      final button = find.widgetWithText(
        OutlinedButton,
        ReplyCopy.sendWithoutQuote,
      );
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      final failedId = _entries(tester).single.clientMessageId;

      await tester.tap(button);
      await tester.pumpAndSettle();
      final entries = _entries(tester);
      expect(entries, hasLength(1));
      expect(entries.single.clientMessageId, isNot(failedId));
      expect(entries.single.replyToMessageId, isNull);
      expect(entries.single.replyText, _mockReply);
      expect(find.text(ReplyCopy.sendWithoutQuote), findsNothing);
      expect(find.byType(QuotedReply), findsNothing);
      expect(backend.repo.storedMessageCount, 1);
    });

    testWidgets('teks internal tidak pernah tampil (VQA-37)', (tester) async {
      await _open(tester);
      await _send(tester, 'Halo');
      await _replyViaMenu(tester, find.byType(AssistantMessage));
      await _send(tester, 'yang ini');
      expect(find.textContaining('[Konteks balasan]'), findsNothing);
      expect(find.textContaining('[Pesan yang dibalas'), findsNothing);
      final ids = _entries(tester)
          .expand((e) => [e.assistantMessageId, e.messageId, e.jobId])
          .whereType<String>();
      for (final id in ids) {
        expect(find.textContaining(id), findsNothing);
      }
    });

    for (final width in [320.0, 412.0]) {
      testWidgets('lebar $width, teks 2,0: bar + kutipan tanpa overflow', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width * 3, 800 * 3);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _open(tester);
        await _send(tester, 'Halo');
        await _replyViaMenu(tester, find.byType(AssistantMessage));
        await _send(tester, 'yang ini');
        await _replyViaMenu(tester, find.byType(AssistantMessage).last);
        expect(tester.takeException(), isNull);
        expect(find.byType(ReplyPreviewBar), findsOneWidget);
        expect(find.byType(QuotedReply), findsOneWidget);
        expect(find.byType(TextField), findsOneWidget);
      });
    }
  });
}
