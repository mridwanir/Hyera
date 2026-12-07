import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/features/chat/domain/chat_entry.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';

import 'helpers/test_overrides.dart';

void main() {
  late TestBackend backend;
  late ProviderContainer container;

  setUp(() async {
    backend = TestBackend();
    await backend.signIn();
    container = ProviderContainer(overrides: backend.overrides);
  });
  tearDown(() => container.dispose());

  ChatController controller() =>
      container.read(chatControllerProvider.notifier);
  List<ChatEntry> entries() => container.read(chatControllerProvider);

  test('kirim → queued → poll → done dengan balasan mock', () async {
    final seen = <ChatEntryStatus>[];
    container.listen(
      chatControllerProvider,
      (_, next) => seen.add(next.single.status),
    );
    await controller().send('Tampilkan task hari ini');

    final e = entries().single;
    expect(e.clientMessageId, 'msg-demo-001');
    expect(e.status, ChatEntryStatus.done);
    expect(e.jobId, 'job-demo-001');
    expect(e.replyText, contains('balasan demo'));
    expect(e.sourceStatus, 'ok');
    expect(
      seen,
      containsAllInOrder([
        ChatEntryStatus.sending,
        ChatEntryStatus.queued,
        ChatEntryStatus.running,
        ChatEntryStatus.done,
      ]),
    );
    expect(backend.repo.storedMessageCount, 1);
  });

  test('teks kosong tidak dikirim', () async {
    await controller().send('   ');
    expect(entries(), isEmpty);
    expect(backend.repo.storedMessageCount, 0);
  });

  test('respons kirim hilang lalu kirim ulang: key sama, tidak '
      'menggandakan pesan', () async {
    backend.scenario = MockScenario.ackLost;
    await controller().send('Tampilkan task hari ini');
    var e = entries().single;
    expect(e.status, ChatEntryStatus.error);
    expect(e.canResend, isTrue);
    // Server mock sudah menyimpan pesan walau client melihat timeout.
    expect(backend.repo.storedMessageCount, 1);

    backend.scenario = MockScenario.normal;
    await controller().resend(e.clientMessageId);
    e = entries().single;
    expect(e.status, ChatEntryStatus.done);
    expect(e.jobId, 'job-demo-001');
    expect(backend.repo.storedMessageCount, 1);
  });

  test('jaringan gagal → error aman dan bisa kirim ulang', () async {
    backend.scenario = MockScenario.networkError;
    await controller().send('Halo');
    final e = entries().single;
    expect(e.status, ChatEntryStatus.error);
    expect(e.errorMessage, contains('Tidak dapat terhubung'));
    expect(e.canResend, isTrue);
    expect(backend.repo.storedMessageCount, 0);
  });

  test('job gagal → error dari server, tanpa saran kirim ulang', () async {
    backend.scenario = MockScenario.jobFails;
    await controller().send('Halo');
    final e = entries().single;
    expect(e.status, ChatEntryStatus.error);
    expect(e.errorMessage, 'HYERA gagal memproses pesan demo ini.');
    expect(e.correlationId, 'corr-demo-job');
    expect(e.canResend, isFalse);
  });

  test('respons job rusak → error aman, tidak crash', () async {
    backend.scenario = MockScenario.malformedResponse;
    await controller().send('Halo');
    final e = entries().single;
    expect(e.status, ChatEntryStatus.error);
    expect(e.errorMessage, contains('tidak dapat dibaca'));
  });

  group('idempotency mock server', () {
    test('replay key sama → job sama', () async {
      const req = SubmitMessageRequest(
        clientMessageId: 'msg-demo-001',
        text: 'Tampilkan task hari ini',
      );
      final a = await backend.repo.submitMessage(req);
      final b = await backend.repo.submitMessage(req);
      expect(b.jobId, a.jobId);
      expect(b.messageId, a.messageId);
      expect(backend.repo.storedMessageCount, 1);
    });

    test('key sama, payload beda → 409 idempotency_conflict', () async {
      await backend.repo.submitMessage(
        const SubmitMessageRequest(clientMessageId: 'msg-demo-001', text: 'A'),
      );
      await expectLater(
        backend.repo.submitMessage(
          const SubmitMessageRequest(
            clientMessageId: 'msg-demo-001',
            text: 'B',
          ),
        ),
        throwsA(
          isA<ApiFailure>()
              .having((f) => f.code, 'code', 'idempotency_conflict')
              .having((f) => f.httpStatus, 'status', 409),
        ),
      );
      expect(backend.repo.storedMessageCount, 1);
    });

    test('dua pesan identik dengan key berbeda tetap dua pesan', () async {
      await controller().send('Sama');
      await controller().send('Sama');
      expect(entries().map((e) => e.jobId), ['job-demo-001', 'job-demo-002']);
      expect(backend.repo.storedMessageCount, 2);
    });
  });

  group('PollPolicy', () {
    const p = PollPolicy();
    test('menghormati retry_after_ms dengan batas maxDelay', () {
      expect(p.delayFor(0, 1000), const Duration(seconds: 1));
      expect(p.delayFor(0, 60000), const Duration(seconds: 5));
    });
    test('backoff eksponensial tanpa retry_after_ms', () {
      expect(p.delayFor(0, null), const Duration(milliseconds: 500));
      expect(p.delayFor(1, null), const Duration(seconds: 1));
      expect(p.delayFor(10, null), const Duration(seconds: 5));
    });
  });
}
