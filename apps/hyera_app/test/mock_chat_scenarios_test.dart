import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/backend/models.dart';

import 'helpers/test_overrides.dart';

void main() {
  late TestBackend b;
  late DateTime clock;
  var n = 0;

  setUp(() async {
    clock = DateTime.utc(2026, 12, 7, 10);
    b = TestBackend(now: () => clock);
    await b.signIn();
    n = 0;
  });

  String id() => 'msg-${(++n).toString().padLeft(16, '0')}';

  Future<JobAccepted> send(String text, {String? key, String? replyTo}) =>
      b.repo.submitMessage(
        SubmitMessageRequest(
          clientMessageId: key ?? id(),
          text: text,
          replyToMessageId: replyTo,
        ),
      );

  Future<Job> finish(String jobId) async {
    for (var i = 0; i < 6; i++) {
      final j = await b.repo.getJob(jobId);
      if (j.status.stopsPolling) return j;
    }
    throw StateError('job tidak selesai');
  }

  Matcher failure(String code, [int? status]) => throwsA(
    isA<ApiFailure>()
        .having((f) => f.code, 'code', code)
        .having((f) => f.httpStatus, 'status', status ?? anything),
  );

  group('idempotency', () {
    test(
      'replay key sama: job sama, status saat ini, tanpa pesan baru',
      () async {
        final a = await send('halo', key: 'msg-aaaaaaaaaaaaaaaa');
        await b.repo.getJob(a.jobId);
        await b.repo.getJob(a.jobId);
        final again = await send('halo', key: 'msg-aaaaaaaaaaaaaaaa');
        expect(again.jobId, a.jobId);
        expect(again.messageId, a.messageId);
        expect(again.requestId, a.requestId);
        expect(again.status, JobStatus.running);
        expect(b.repo.storedMessageCount, 1);
      },
    );

    test('key sama payload beda → 409 idempotency_conflict', () async {
      await send('halo', key: 'msg-aaaaaaaaaaaaaaaa');
      await expectLater(
        send('beda', key: 'msg-aaaaaaaaaaaaaaaa'),
        failure('idempotency_conflict', 409),
      );
    });

    test('dua pesan identik key beda → dua job', () async {
      final a = await send('halo');
      final c = await send('halo');
      expect(c.jobId, isNot(a.jobId));
    });
  });

  group('validasi dan batas', () {
    test('4000 karakter diterima, 4001 → 413', () async {
      await send('a' * 4000);
      await expectLater(send('a' * 4001), failure('payload_too_large', 413));
    });

    test('kosong / karakter kontrol → 422', () async {
      await expectLater(send('   '), failure('invalid_request', 422));
      await expectLater(send('a\u0007b'), failure('invalid_request', 422));
    });

    test(
      'maks 2 job aktif → 429 + Retry-After; lega setelah selesai',
      () async {
        final a = await send('satu');
        await send('dua');
        await expectLater(
          send('tiga'),
          throwsA(
            isA<ApiFailure>()
                .having((f) => f.code, 'code', 'rate_limited')
                .having((f) => f.retryable, 'retryable', isTrue)
                .having((f) => f.retryAfter, 'retryAfter', isNotNull),
          ),
        );
        await finish(a.jobId);
        await send('tiga');
      },
    );

    test('chat dimatikan → 503 chat_unavailable, tidak retryable', () async {
      b.scenario = MockScenario.chatUnavailable;
      await expectLater(send('x'), failure('chat_unavailable', 503));
      await expectLater(
        b.repo.listMessages(),
        failure('chat_unavailable', 503),
      );
    });

    test('reply_to tak dikenal / pesan user → 404', () async {
      final a = await send('halo');
      await expectLater(
        send('ya', replyTo: 'tidak-ada'),
        failure('not_found', 404),
      );
      await expectLater(
        send('ya', replyTo: a.messageId),
        failure('not_found', 404),
      );
    });
  });

  group('siklus job', () {
    test('queued → running → succeeded dengan retry_after_ms', () async {
      final a = await send('halo');
      final j1 = await b.repo.getJob(a.jobId);
      expect(j1.status, JobStatus.queued);
      expect(j1.retryAfterMs, isNotNull);
      expect((await b.repo.getJob(a.jobId)).status, JobStatus.running);
      final j3 = await b.repo.getJob(a.jobId);
      expect(j3.status, JobStatus.succeeded);
      expect(j3.retryAfterMs, isNull);
      expect(j3.result?.text, contains('balasan demo'));
    });

    test('job lambat tidak pernah selesai (untuk batas polling)', () async {
      b.scenario = MockScenario.slowJob;
      final a = await send('halo');
      for (var i = 0; i < 20; i++) {
        final j = await b.repo.getJob(a.jobId);
        expect(j.status.stopsPolling, isFalse);
      }
    });

    test('job gagal core_error dan job_timeout (outcome_unknown)', () async {
      b.scenario = MockScenario.jobFails;
      final f = await finish((await send('a')).jobId);
      expect((f.error?.code, f.outcomeUnknown), ('core_error', false));
      b.scenario = MockScenario.jobTimeout;
      final t = await finish((await send('b')).jobId);
      expect(t.status, JobStatus.failed);
      expect((t.error?.code, t.outcomeUnknown), ('job_timeout', true));
    });

    test('job milik orang lain / tak ada → 404', () async {
      await expectLater(b.repo.getJob('tidak-ada'), failure('not_found', 404));
    });
  });

  group('cancel', () {
    test('queued → cancelled langsung, tanpa outcome_unknown', () async {
      final a = await send('halo');
      final c = await b.repo.cancelJob(a.jobId);
      expect(c.status, JobStatus.cancelled);
      final j = await b.repo.getJob(a.jobId);
      expect(j.status, JobStatus.cancelled);
      expect(j.outcomeUnknown, isFalse);
    });

    test('running → cancel_requested → cancelled + outcome_unknown, balasan '
        'tetap masuk riwayat', () async {
      final a = await send('halo');
      await b.repo.getJob(a.jobId);
      await b.repo.getJob(a.jobId); // running
      final c = await b.repo.cancelJob(a.jobId);
      expect(c.status, JobStatus.cancelRequested);
      final j = await b.repo.getJob(a.jobId);
      expect(j.status, JobStatus.cancelled);
      expect(j.outcomeUnknown, isTrue);
      expect(j.error?.code, 'cancelled');
      final h = await b.repo.listMessages();
      expect(h.items.first.role, MessageRole.assistant);
    });

    test('cancel pada job final: idempoten', () async {
      final a = await send('halo');
      await finish(a.jobId);
      expect((await b.repo.cancelJob(a.jobId)).status, JobStatus.succeeded);
      expect((await b.repo.cancelJob(a.jobId)).status, JobStatus.succeeded);
    });
  });

  group('konfirmasi', () {
    Future<HistoryMessage> preview() async {
      b.scenario = MockScenario.needsConfirmation;
      final a = await send('catat pengeluaran contoh 10 ribu');
      final j = await finish(a.jobId);
      expect(j.status, JobStatus.awaitingConfirmation);
      expect(j.confirmation?.summary, 'Pengeluaran Contoh Rp10.000');
      expect(
        j.confirmation!.expiresAt,
        clock.add(MockHyeraRepository.confirmationTtl),
      );
      expect(j.result?.assistantMessageId, isNotNull);
      return (await b.repo.listMessages()).items.first;
    }

    test('pratinjau muncul di riwayat dengan confirmation', () async {
      final m = await preview();
      expect(m.role, MessageRole.assistant);
      expect(m.confirmation, isNotNull);
    });

    test('"ya" = pesan baru → job baru → tercatat sekali', () async {
      final m = await preview();
      final y = await send('ya', replyTo: m.messageId);
      final j = await finish(y.jobId);
      expect(j.status, JobStatus.succeeded);
      expect(j.result?.text, contains('dicatat'));
      expect(b.repo.confirmedActionCount, 1);
    });

    test('"batal" → tidak tercatat', () async {
      final m = await preview();
      final y = await send('batal', replyTo: m.messageId);
      final j = await finish(y.jobId);
      expect(j.result?.text, contains('Tidak ada yang dicatat'));
      expect(b.repo.confirmedActionCount, 0);
    });

    test('kedaluwarsa: keputusan di server, "ya" tidak mencatat', () async {
      final m = await preview();
      clock = clock.add(const Duration(minutes: 6));
      final y = await send('ya', replyTo: m.messageId);
      final j = await finish(y.jobId);
      expect(j.result?.text, contains('kedaluwarsa'));
      expect(b.repo.confirmedActionCount, 0);
    });

    test(
      'skenario kedaluwarsa: expires_at sudah lewat saat pratinjau',
      () async {
        b.scenario = MockScenario.confirmationExpired;
        final j = await finish((await send('catat x')).jobId);
        expect(j.confirmation!.isExpiredAt(clock), isTrue);
      },
    );
  });

  group('riwayat', () {
    test('terbaru dulu, berisi pesan user dan asisten', () async {
      final a = await send('halo');
      await finish(a.jobId);
      final p = await b.repo.listMessages();
      expect(p.items.map((m) => m.role), [
        MessageRole.assistant,
        MessageRole.user,
      ]);
      expect(p.items.last.text, 'halo');
      expect(p.items.first.jobId, a.jobId);
      expect(p.nextCursor, isNull);
    });

    test(
      'berhalaman: 60 pesan → 30 + 30, cursor opak, tanpa duplikat',
      () async {
        b.scenario = MockScenario.longHistory;
        final p1 = await b.repo.listMessages(limit: 30);
        expect(p1.items, hasLength(30));
        expect(p1.nextCursor, isNotNull);
        final p2 = await b.repo.listMessages(limit: 30, before: p1.nextCursor);
        expect(p2.items, hasLength(30));
        expect(p2.nextCursor, isNull);
        final ids = {...p1.items, ...p2.items}.map((m) => m.messageId).toSet();
        expect(ids, hasLength(60));
        expect(
          p1.items.first.createdAt.isAfter(p2.items.first.createdAt),
          isTrue,
        );
      },
    );

    test('kursor tidak valid → 422', () async {
      await expectLater(
        b.repo.listMessages(before: 'ngawur'),
        failure('invalid_request', 422),
      );
    });
  });
}
