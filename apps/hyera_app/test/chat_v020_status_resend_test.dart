// app-v0.2.0 Fase 1: D1 status per pesan + D2 kirim ulang aman
// (app-design-v1.1, screen-specifications "S04 Chat — App v0.2").
// Data sintetis saja.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/api/dio_client.dart';
import 'package:hyera_app/core/api/token_store.dart';
import 'package:hyera_app/core/backend/http_hyera_repository.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/backend/repository_providers.dart';
import 'package:hyera_app/core/config/app_config.dart';
import 'package:hyera_app/core/theme/app_theme.dart';
import 'package:hyera_app/core/widgets/hyera_icons.dart';
import 'package:hyera_app/features/chat/domain/chat_entry.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';

import 'helpers/fake_server_adapter.dart';
import 'helpers/icons.dart';
import 'helpers/test_overrides.dart';

const _post = 'POST /api/v1/messages';
const _job = 'GET /api/v1/jobs/job-demo-001';

ChatEntry _e(
  ChatEntryStatus status, {
  String? jobId,
  String? messageId,
  bool fromHistory = false,
  bool cancelRequested = false,
  bool outcomeUnknown = false,
  bool processFailed = false,
}) => ChatEntry(
  clientMessageId: 'msg-demo-001',
  text: 'halo',
  status: status,
  jobId: jobId,
  messageId: messageId,
  fromHistory: fromHistory,
  cancelRequested: cancelRequested,
  outcomeUnknown: outcomeUnknown,
  processFailed: processFailed,
);

/// Controller chat di atas repository HTTP + adapter palsu: kunci yang
/// benar-benar dikirim (`Idempotency-Key`, `client_message_id`) teramati.
({ProviderContainer container, FakeServerAdapter server}) _httpChat(
  Map<String, Object Function(RequestOptions)> routes, {
  required DateTime Function() now,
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
      chatClockProvider.overrideWithValue(now),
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
  group('D1: status tampilan diturunkan dari kontrak', () {
    test('aktif: Mengirim → Terkirim → Diproses → Menghentikan', () {
      expect(
        _e(ChatEntryStatus.sending).displayStatus,
        MessageDisplayStatus.sending,
      );
      expect(
        _e(ChatEntryStatus.queued, jobId: 'j').displayStatus,
        MessageDisplayStatus.accepted,
      );
      expect(
        _e(ChatEntryStatus.running, jobId: 'j').displayStatus,
        MessageDisplayStatus.running,
      );
      expect(
        _e(
          ChatEntryStatus.running,
          jobId: 'j',
          cancelRequested: true,
        ).displayStatus,
        MessageDisplayStatus.stopping,
      );
    });

    test(
      'R1: selesai tanpa label; pesan riwayat aktif/selesai tanpa label',
      () {
        expect(_e(ChatEntryStatus.done, jobId: 'j').displayStatus, isNull);
        expect(
          _e(ChatEntryStatus.done, jobId: 'j', fromHistory: true).displayStatus,
          isNull,
        );
        expect(
          _e(
            ChatEntryStatus.running,
            jobId: 'j',
            fromHistory: true,
          ).displayStatus,
          isNull,
        );
      },
    );

    test('gagal sebelum 202 → Gagal terkirim', () {
      expect(
        _e(ChatEntryStatus.error).displayStatus,
        MessageDisplayStatus.sendFailed,
      );
    });

    test(
      'job failed pasti → Gagal diproses; outcome_unknown → belum pasti',
      () {
        expect(
          _e(
            ChatEntryStatus.error,
            jobId: 'j',
            messageId: 'm',
            processFailed: true,
          ).displayStatus,
          MessageDisplayStatus.processFailed,
        );
        expect(
          _e(
            ChatEntryStatus.error,
            jobId: 'j',
            messageId: 'm',
            processFailed: true,
            outcomeUnknown: true,
          ).displayStatus,
          MessageDisplayStatus.uncertain,
        );
      },
    );

    test('status job tak terbaca setelah 202 → Hasil belum pasti', () {
      // Mis. GET /jobs gagal: pesan sudah diterima, hasil tidak diketahui.
      expect(
        _e(ChatEntryStatus.error, jobId: 'j', messageId: 'm').displayStatus,
        MessageDisplayStatus.uncertain,
      );
      expect(
        _e(ChatEntryStatus.unknown, jobId: 'j').displayStatus,
        MessageDisplayStatus.uncertain,
      );
    });

    test(
      'cancelled → Dihentikan; cancelled + outcome_unknown → belum pasti',
      () {
        expect(
          _e(ChatEntryStatus.cancelled, jobId: 'j').displayStatus,
          MessageDisplayStatus.cancelled,
        );
        expect(
          _e(
            ChatEntryStatus.cancelled,
            jobId: 'j',
            outcomeUnknown: true,
          ).displayStatus,
          MessageDisplayStatus.uncertain,
        );
      },
    );
  });

  group('D2: controller (mock)', () {
    late TestBackend backend;
    late ProviderContainer container;
    late DateTime clock;

    setUp(() async {
      clock = DateTime.utc(2026, 12, 9, 10);
      backend = TestBackend(now: () => clock);
      await backend.signIn();
      container = ProviderContainer(overrides: backend.overrides);
    });
    tearDown(() => container.dispose());

    ChatController ctl() => container.read(chatControllerProvider.notifier);
    ChatEntry entry() => container.read(chatControllerProvider).single;

    test('Mengirim → Terkirim → Diproses teramati, lalu tanpa label', () async {
      final seen = <MessageDisplayStatus?>[];
      container.listen(chatControllerProvider, (_, n) {
        final s = n.single.displayStatus;
        if (seen.isEmpty || seen.last != s) seen.add(s);
      });
      await ctl().send('halo');
      expect(seen, [
        MessageDisplayStatus.sending,
        MessageDisplayStatus.accepted,
        MessageDisplayStatus.running,
        null,
      ]);
    });

    test(
      'tanpa koneksi → Gagal terkirim, kode disimpan, bisa kirim ulang',
      () async {
        backend.scenario = MockScenario.networkError;
        await ctl().send('halo');
        final e = entry();
        expect(e.displayStatus, MessageDisplayStatus.sendFailed);
        expect(e.errorCode, ApiErrorCode.networkUnavailable);
        expect(e.canResend, isTrue);
        expect(e.resendAfter, isNull);
        expect(e.text, 'halo');
        expect(
          sendFailedExplanation(e),
          '${ChatCopy.sendFailedOffline} ${ChatCopy.sendFailedExplain}',
        );
      },
    );

    test('429 → resendAfter dari Retry-After; kirim ulang ditahan', () async {
      backend.scenario = MockScenario.rateLimited;
      await ctl().send('halo');
      final e = entry();
      expect(e.errorCode, ApiErrorCode.rateLimited);
      expect(e.resendAfter, clock.add(const Duration(seconds: 30)));
      expect(
        sendFailedExplanation(e),
        '${ChatCopy.sendFailedRateLimited} ${ChatCopy.sendFailedExplain}',
      );
      backend.scenario = MockScenario.normal;
      clock = clock.add(const Duration(seconds: 29));
      await ctl().resend(e.clientMessageId);
      expect(entry().status, ChatEntryStatus.error);
      expect(backend.repo.storedMessageCount, 0);
      clock = clock.add(const Duration(seconds: 1));
      await ctl().resend(e.clientMessageId);
      expect(entry().displayStatus, isNull);
      expect(entry().resendAfter, isNull);
      expect(backend.repo.storedMessageCount, 1);
    });

    test('job failed → Gagal diproses, tidak bisa kirim ulang', () async {
      backend.scenario = MockScenario.jobFails;
      await ctl().send('halo');
      final e = entry();
      expect(e.displayStatus, MessageDisplayStatus.processFailed);
      expect(e.canResend, isFalse);
      await ctl().resend(e.clientMessageId);
      expect(entry().displayStatus, MessageDisplayStatus.processFailed);
      expect(backend.repo.storedMessageCount, 1);
    });

    test(
      'job_timeout (outcome_unknown) → belum pasti, tanpa kirim ulang',
      () async {
        backend.scenario = MockScenario.jobTimeout;
        await ctl().send('halo');
        final e = entry();
        expect(e.displayStatus, MessageDisplayStatus.uncertain);
        expect(e.canResend, isFalse);
        await ctl().resend(e.clientMessageId);
        expect(backend.repo.storedMessageCount, 1);
      },
    );
  });

  group('D2: kunci kirim ulang di kontrak (adapter HTTP palsu)', () {
    test('gagal jaringan lalu kirim ulang: dua POST, key & id sama', () async {
      var attempt = 0;
      final s = _httpChat({
        _post: (_) => ++attempt == 1
            ? DioExceptionType.connectionError
            : FakeReply(202, fixture('message_accepted.json')),
        _job: (_) => FakeReply(200, fixture('job_succeeded.json')),
      }, now: () => DateTime.utc(2026, 12, 9, 10));
      final ctl = s.container.read(chatControllerProvider.notifier);
      await ctl.send('halo');
      var e = s.container.read(chatControllerProvider).single;
      expect(e.displayStatus, MessageDisplayStatus.sendFailed);

      await ctl.resend(e.clientMessageId);
      e = s.container.read(chatControllerProvider).single;
      expect(e.displayStatus, isNull);
      expect(e.replyText, 'Balasan demo sintetis.');

      final posts = _posts(s.server);
      expect(posts, hasLength(2));
      for (final r in posts) {
        expect(r.headers['Idempotency-Key'], 'msg-demo-001');
        expect((r.data as Map)['client_message_id'], 'msg-demo-001');
      }
    });

    test('429 + Retry-After 12 → hitung mundur, lalu key sama', () async {
      var now = DateTime.utc(2026, 12, 9, 10);
      var attempt = 0;
      final s = _httpChat({
        _post: (_) => ++attempt == 1
            ? FakeReply(
                429,
                fixture('error_rate_limited.json'),
                headers: {'retry-after': '12'},
              )
            : FakeReply(202, fixture('message_accepted.json')),
        _job: (_) => FakeReply(200, fixture('job_succeeded.json')),
      }, now: () => now);
      final ctl = s.container.read(chatControllerProvider.notifier);
      await ctl.send('halo');
      final e = s.container.read(chatControllerProvider).single;
      expect(e.resendAfter, now.add(const Duration(seconds: 12)));

      await ctl.resend(e.clientMessageId);
      expect(_posts(s.server), hasLength(1));

      now = now.add(const Duration(seconds: 12));
      await ctl.resend(e.clientMessageId);
      final posts = _posts(s.server);
      expect(posts, hasLength(2));
      expect(posts.last.headers['Idempotency-Key'], 'msg-demo-001');
    });

    test('job failed → tidak ada POST kedua', () async {
      final s = _httpChat({
        _post: (_) => FakeReply(202, fixture('message_accepted.json')),
        _job: (_) => FakeReply(200, fixture('job_failed.json')),
      }, now: () => DateTime.utc(2026, 12, 9, 10));
      final ctl = s.container.read(chatControllerProvider.notifier);
      await ctl.send('halo');
      final e = s.container.read(chatControllerProvider).single;
      expect(e.displayStatus, MessageDisplayStatus.processFailed);
      expect(e.errorMessage, 'HYERA gagal memproses pesan.');
      await ctl.resend(e.clientMessageId);
      expect(_posts(s.server), hasLength(1));
    });

    test(
      'GET /jobs gagal setelah 202 → belum pasti, tanpa POST kedua',
      () async {
        final s = _httpChat({
          _post: (_) => FakeReply(202, fixture('message_accepted.json')),
          _job: (_) => DioExceptionType.connectionError,
        }, now: () => DateTime.utc(2026, 12, 9, 10));
        final ctl = s.container.read(chatControllerProvider.notifier);
        await ctl.send('halo');
        final e = s.container.read(chatControllerProvider).single;
        expect(e.displayStatus, MessageDisplayStatus.uncertain);
        expect(e.canResend, isFalse);
        await ctl.resend(e.clientMessageId);
        expect(_posts(s.server), hasLength(1));
      },
    );
  });

  group('D1: MessageStatusLine', () {
    Widget wrap(Widget child, {Brightness b = Brightness.light}) => MaterialApp(
      theme: b == Brightness.light ? AppTheme.light() : AppTheme.dark(),
      home: Scaffold(body: Center(child: child)),
    );

    for (final s in MessageDisplayStatus.values) {
      testWidgets('label + semantik untuk ${s.name}', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(wrap(MessageStatusLine(status: s)));
        final label = messageStatusLabel(s);
        expect(find.text(label), findsOneWidget);
        final node = tester.getSemantics(find.byType(MessageStatusLine));
        expect(node.label, 'Status pesan: $label');
        final live = node.getSemanticsData().flagsCollection.isLiveRegion;
        // Hanya status gagal/belum pasti yang diumumkan (bukan tiap poll).
        expect(
          live,
          s == MessageDisplayStatus.sendFailed ||
              s == MessageDisplayStatus.processFailed ||
              s == MessageDisplayStatus.uncertain,
        );
        handle.dispose();
      });
    }

    testWidgets('label memakai warna teks (bukan merah) di dua tema', (
      tester,
    ) async {
      for (final b in Brightness.values) {
        await tester.pumpWidget(
          wrap(
            const MessageStatusLine(status: MessageDisplayStatus.sendFailed),
            b: b,
          ),
        );
        final ctx = tester.element(find.byType(MessageStatusLine));
        final scheme = Theme.of(ctx).colorScheme;
        final text = tester.widget<Text>(find.text(ChatCopy.statusSendFailed));
        expect(text.style?.color, scheme.onSurface);
        final icon = tester.widget<HyeraIcon>(findHyeraIcon(HyeraIcons.alert));
        expect(icon.color, scheme.error);
      }
    });
  });

  group('D1/D2: layar Chat', () {
    late DateTime clock;

    Future<TestBackend> open(
      WidgetTester tester, {
      MockScenario scenario = MockScenario.normal,
      PollPolicy? policy,
    }) async {
      clock = DateTime.utc(2026, 12, 9, 10);
      final backend = TestBackend(
        now: () => clock,
        policy:
            policy ??
            const PollPolicy(
              initialDelay: Duration.zero,
              maxDelay: Duration.zero,
              maxAttempts: 6,
            ),
      );
      await tester.runAsync(backend.signIn);
      await tester.pumpWidget(
        ProviderScope(overrides: backend.overrides, child: const HyeraApp()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(NavKeys.chat));
      await tester.pumpAndSettle();
      // Skenario berlaku untuk kirim pesan (setelah pairing & riwayat).
      backend.scenario = scenario;
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
      });
      return backend;
    }

    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
      await tester.tap(find.byTooltip('Kirim'));
    }

    ButtonStyleButton resendButton(WidgetTester tester) =>
        tester.widget<ButtonStyleButton>(
          find.ancestor(
            of: findHyeraIcon(HyeraIcons.retry),
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
        );

    testWidgets('job berjalan → "Diproses…" lalu label hilang', (tester) async {
      await open(
        tester,
        scenario: MockScenario.slowJob,
        policy: const PollPolicy(maxAttempts: 50),
      );
      await type(tester, 'Halo');
      await tester.pump(const Duration(seconds: 3));
      expect(find.text(ChatCopy.statusRunning), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      // Habiskan polling (batas ±200 dtk) agar tidak ada timer tersisa.
      await tester.pump(const Duration(seconds: 205));
      await tester.pumpAndSettle();
    });

    testWidgets('gagal terkirim: bubble tetap, tepi error, kirim ulang aman', (
      tester,
    ) async {
      final b = await open(tester, scenario: MockScenario.networkError);
      await type(tester, 'Halo');
      await tester.pumpAndSettle();
      expect(find.text('Halo'), findsOneWidget);
      expect(find.text(ChatCopy.statusSendFailed), findsOneWidget);
      expect(find.textContaining('tidak akan memprosesnya dua kali'), findsOne);
      final bubble = tester.widget<UserBubble>(find.byType(UserBubble));
      expect(bubble.failed, isTrue);
      expect(resendButton(tester).onPressed, isNotNull);
      // Tidak ada kirim ulang otomatis.
      expect(b.repo.storedMessageCount, 0);

      b.scenario = MockScenario.normal;
      await tester.tap(find.text(ChatCopy.resend));
      await tester.pumpAndSettle();
      expect(find.textContaining('balasan demo'), findsOneWidget);
      expect(find.text(ChatCopy.statusSendFailed), findsNothing);
      expect(tester.widget<UserBubble>(find.byType(UserBubble)).failed, false);
      expect(b.repo.storedMessageCount, 1);
    });

    testWidgets('429: tombol nonaktif dengan hitung mundur lalu aktif', (
      tester,
    ) async {
      final b = await open(tester, scenario: MockScenario.rateLimited);
      await type(tester, 'Halo');
      await tester.pumpAndSettle();
      expect(
        find.textContaining(ChatCopy.sendFailedRateLimited),
        findsOneWidget,
      );
      expect(find.text(ChatCopy.resendCountdown(30)), findsOneWidget);
      expect(resendButton(tester).onPressed, isNull);

      clock = clock.add(const Duration(seconds: 18));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(ChatCopy.resendCountdown(12)), findsOneWidget);
      expect(resendButton(tester).onPressed, isNull);

      b.scenario = MockScenario.normal;
      clock = clock.add(const Duration(seconds: 12));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(ChatCopy.resend), findsOneWidget);
      expect(resendButton(tester).onPressed, isNotNull);
      await tester.tap(find.text(ChatCopy.resend));
      await tester.pumpAndSettle();
      expect(find.textContaining('balasan demo'), findsOneWidget);
      expect(b.repo.storedMessageCount, 1);
    });

    testWidgets('ada pesan aktif lain → Kirim ulang nonaktif + alasan', (
      tester,
    ) async {
      final b = await open(
        tester,
        scenario: MockScenario.networkError,
        policy: const PollPolicy(maxAttempts: 50),
      );
      await type(tester, 'Pertama');
      await tester.pumpAndSettle();
      b.scenario = MockScenario.slowJob;
      await type(tester, 'Kedua');
      await tester.pump(const Duration(seconds: 3));
      expect(find.text(ChatCopy.resendWaitActive), findsOneWidget);
      expect(resendButton(tester).onPressed, isNull);
      await tester.pump(const Duration(seconds: 205));
      await tester.pumpAndSettle();
    });

    testWidgets('tidak retryable (413) → safe_message tanpa tombol', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: FailedMessageActions(
              entry: const ChatEntry(
                clientMessageId: 'msg-demo-001',
                text: 'halo',
                status: ChatEntryStatus.error,
                errorMessage: 'Pesan terlalu besar.',
                errorCode: ApiErrorCode.payloadTooLarge,
                correlationId: 'corr-demo-413',
              ),
              busy: false,
              now: () => DateTime.utc(2026, 12, 9, 10),
              onResend: () => fail('tidak boleh kirim ulang'),
            ),
          ),
        ),
      );
      expect(find.text('Pesan terlalu besar.'), findsOneWidget);
      expect(find.text(ChatCopy.resend), findsNothing);
      expect(find.textContaining('tidak akan memprosesnya'), findsNothing);
      expect(find.textContaining('corr-demo-413'), findsNothing);
      await tester.tap(find.text(ChatCopy.details));
      await tester.pump();
      expect(
        find.text('${ChatCopy.supportCode}: corr-demo-413'),
        findsOneWidget,
      );
    });

    testWidgets('gagal diproses: kartu merah, Tulis ulang hanya mengisi draf', (
      tester,
    ) async {
      final b = await open(tester, scenario: MockScenario.jobFails);
      await type(tester, 'Catat sesuatu');
      await tester.pumpAndSettle();
      expect(find.text(ChatCopy.statusProcessFailed), findsOneWidget);
      expect(find.text(ChatCopy.processFailedTitle), findsOneWidget);
      expect(find.text(ChatCopy.resend), findsNothing);
      expect(find.text(ChatCopy.reloadHistory), findsNothing);
      // Kode bantuan tersembunyi sampai "Detail" diketuk (VQA-31).
      expect(find.textContaining('corr-demo'), findsNothing);
      await tester.tap(find.text(ChatCopy.details));
      await tester.pumpAndSettle();
      expect(
        find.text('${ChatCopy.supportCode}: corr-demo-job'),
        findsOneWidget,
      );

      await tester.tap(find.text(ChatCopy.rewrite));
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'Catat sesuatu');
      expect(find.text(ChatCopy.rewriteHint), findsOneWidget);
      // R2: tidak ada pengiriman tanpa tap Kirim.
      expect(b.repo.storedMessageCount, 1);

      await tester.tap(find.byTooltip('Kirim'));
      await tester.pumpAndSettle();
      // Pesan baru (key baru), bukan kirim ulang key lama.
      expect(b.repo.storedMessageCount, 2);
    });

    testWidgets('hasil belum pasti: kartu kuning, hanya Muat ulang riwayat', (
      tester,
    ) async {
      await open(tester, scenario: MockScenario.jobTimeout);
      await type(tester, 'Catat sesuatu');
      await tester.pumpAndSettle();
      expect(find.text(ChatCopy.statusUncertain), findsNWidgets(2));
      expect(find.text(ChatCopy.uncertainBody), findsOneWidget);
      expect(find.text(ChatCopy.reloadHistory), findsOneWidget);
      expect(find.text(ChatCopy.resend), findsNothing);
      expect(find.text(ChatCopy.rewrite), findsNothing);
      // Kartu kuning, bukan merah; bubble tidak bertepi error.
      final ctx = tester.element(find.byType(MessageProblemCard));
      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(MessageProblemCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final color = (box.decoration as BoxDecoration).color;
      expect(color, isNot(Theme.of(ctx).colorScheme.errorContainer));
      expect(tester.widget<UserBubble>(find.byType(UserBubble)).failed, false);
    });
  });
}
