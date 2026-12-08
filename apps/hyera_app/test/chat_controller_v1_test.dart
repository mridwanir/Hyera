import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/features/chat/domain/chat_entry.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';

import 'helpers/test_overrides.dart';

void main() {
  late TestBackend backend;
  late ProviderContainer container;
  late DateTime clock;

  void boot({PollPolicy? policy}) {
    clock = DateTime.utc(2026, 12, 7, 10);
    backend = TestBackend(
      now: () => clock,
      policy:
          policy ??
          const PollPolicy(
            initialDelay: Duration.zero,
            maxDelay: Duration.zero,
            maxAttempts: 8,
          ),
    );
  }

  Future<void> start() async {
    await backend.signIn();
    container = ProviderContainer(overrides: backend.overrides);
    addTearDown(container.dispose);
  }

  setUp(() async {
    boot();
    await start();
  });

  ChatController ctl() => container.read(chatControllerProvider.notifier);
  List<ChatEntry> entries() => container.read(chatControllerProvider);
  ChatMeta meta() => container.read(chatMetaProvider);

  group('kirim: satu pesan aktif dan validasi (VQA-15)', () {
    test('tap ganda tidak mengirim dua pesan', () async {
      final a = ctl().send('halo');
      final b = ctl().send('halo');
      expect(await b, SendResult.busy);
      expect(await a, SendResult.sent);
      expect(backend.repo.storedMessageCount, 1);
      expect(entries(), hasLength(1));
    });

    test('kosong dan >4000 ditolak di client tanpa entri', () async {
      expect(await ctl().send('  \n '), SendResult.empty);
      expect(await ctl().send('a' * 4001), SendResult.tooLong);
      expect(entries(), isEmpty);
      expect(backend.repo.storedMessageCount, 0);
    });

    test('tepat 4000 karakter dikirim', () async {
      expect(await ctl().send('a' * 4000), SendResult.sent);
      expect(entries().single.status, ChatEntryStatus.done);
    });

    test('composer terkunci selama aktif (chatBusyProvider)', () async {
      backend.scenario = MockScenario.slowJob;
      final busy = <bool>[];
      container.listen(chatBusyProvider, (_, n) => busy.add(n));
      await ctl().send('halo');
      expect(busy, contains(true));
      expect(entries().single.status, ChatEntryStatus.unknown);
    });

    test('ack hilang → kirim ulang key sama, pesan tidak ganda', () async {
      backend.scenario = MockScenario.ackLost;
      await ctl().send('halo');
      var e = entries().single;
      expect(
        (e.status, e.canResend, e.jobId),
        (ChatEntryStatus.error, true, null),
      );
      backend.scenario = MockScenario.normal;
      await ctl().resend(e.clientMessageId);
      e = entries().single;
      expect(e.status, ChatEntryStatus.done);
      expect(backend.repo.storedMessageCount, 1);
      expect(e.messageId, isNotNull);
    });

    test('setelah 202 tidak pernah kirim ulang otomatis', () async {
      await ctl().send('halo');
      final e = entries().single;
      expect(e.canResend, isFalse);
      await ctl().resend(e.clientMessageId); // bukan error → diabaikan
      expect(backend.repo.storedMessageCount, 1);
    });

    test(
      '429 saat kirim: retryable, kirim ulang key sama setelah Retry-After',
      () async {
        backend.scenario = MockScenario.rateLimited;
        await ctl().send('halo');
        expect(entries().single.canResend, isTrue);
        backend.scenario = MockScenario.normal;
        // app-v0.2.0 D2: sebelum Retry-After (30 dtk mock) diabaikan.
        await ctl().resend(entries().single.clientMessageId);
        expect(entries().single.status, ChatEntryStatus.error);
        expect(backend.repo.storedMessageCount, 0);
        clock = clock.add(const Duration(seconds: 30));
        await ctl().resend(entries().single.clientMessageId);
        expect(entries().single.clientMessageId, 'msg-demo-001');
        expect(entries().single.status, ChatEntryStatus.done);
        expect(backend.repo.storedMessageCount, 1);
      },
    );
  });

  group('status job (VQA-16)', () {
    test('queued → running → done teramati berurutan', () async {
      final seen = <ChatEntryStatus>[];
      container.listen(chatControllerProvider, (_, n) {
        if (n.isNotEmpty) seen.add(n.last.status);
      });
      await ctl().send('halo');
      expect(
        seen,
        containsAllInOrder([
          ChatEntryStatus.sending,
          ChatEntryStatus.queued,
          ChatEntryStatus.running,
          ChatEntryStatus.done,
        ]),
      );
    });

    test(
      'gagal: pesan server, tanpa kirim ulang, tidak ada outcome_unknown',
      () async {
        backend.scenario = MockScenario.jobFails;
        await ctl().send('halo');
        final e = entries().single;
        expect(e.status, ChatEntryStatus.error);
        expect(e.canResend, isFalse);
        expect(e.outcomeUnknown, isFalse);
      },
    );

    test('job_timeout → error + outcomeUnknown', () async {
      backend.scenario = MockScenario.jobTimeout;
      await ctl().send('halo');
      final e = entries().single;
      expect(e.status, ChatEntryStatus.error);
      expect(e.outcomeUnknown, isTrue);
      expect(e.canResend, isFalse);
    });

    test(
      'batas polling lewat → unknown, tanpa persentase, tanpa kirim ulang',
      () async {
        backend.scenario = MockScenario.slowJob;
        await ctl().send('halo');
        final e = entries().single;
        expect(e.status, ChatEntryStatus.unknown);
        expect(e.errorMessage, unknownStatusMessage);
        expect(e.canResend, isFalse);
        expect(backend.repo.storedMessageCount, 1);
      },
    );

    testWidgets('batas total ±200 dtk (waktu virtual, retry_after 500 ms)', (
      tester,
    ) async {
      boot(policy: const PollPolicy(maxAttempts: 100000));
      await tester.runAsync(start);
      backend.scenario = MockScenario.slowJob;
      unawaited(ctl().send('halo'));
      await tester.pump(const Duration(seconds: 150));
      expect(entries().single.status, isNot(ChatEntryStatus.unknown));
      await tester.pump(const Duration(seconds: 60));
      expect(entries().single.status, ChatEntryStatus.unknown);
    });

    test('503 chat_unavailable saat kirim → flag meta', () async {
      backend.scenario = MockScenario.chatUnavailable;
      await ctl().send('halo');
      expect(meta().chatUnavailable, isTrue);
      expect(entries().single.canResend, isFalse);
    });
  });

  group('konfirmasi', () {
    Future<ChatEntry> preview() async {
      backend.scenario = MockScenario.needsConfirmation;
      await ctl().send('catat pengeluaran contoh 10 ribu');
      backend.scenario = MockScenario.normal;
      final e = entries().single;
      expect(e.status, ChatEntryStatus.done);
      expect(e.confirmation?.summary, isNotNull);
      expect(e.canAnswerConfirmation(clock), isTrue);
      return e;
    }

    test(
      'Ya: pesan biasa "ya" + reply_to pratinjau; tercatat sekali',
      () async {
        final p = await preview();
        final r = await ctl().answerConfirmation(
          p.clientMessageId,
          ConfirmationAnswer.yes,
        );
        expect(r, SendResult.sent);
        final all = entries();
        expect(all, hasLength(2));
        expect(all[0].confirmationAnswer, ConfirmationAnswer.yes);
        expect(all[1].text, 'ya');
        expect(all[1].replyToMessageId, p.assistantMessageId);
        expect(all[1].replyText, contains('dicatat'));
        expect(backend.repo.confirmedActionCount, 1);
      },
    );

    test('kartu tidak bisa dijawab dua kali', () async {
      final p = await preview();
      await ctl().answerConfirmation(p.clientMessageId, ConfirmationAnswer.yes);
      final again = await ctl().answerConfirmation(
        p.clientMessageId,
        ConfirmationAnswer.yes,
      );
      expect(again, SendResult.empty);
      expect(backend.repo.confirmedActionCount, 1);
      expect(entries(), hasLength(2));
    });

    test('Batal: tidak tercatat', () async {
      final p = await preview();
      await ctl().answerConfirmation(p.clientMessageId, ConfirmationAnswer.no);
      expect(entries().last.text, 'batal');
      expect(backend.repo.confirmedActionCount, 0);
    });

    test('kedaluwarsa di client: tidak ada pesan terkirim', () async {
      final p = await preview();
      clock = clock.add(const Duration(minutes: 6));
      final r = await ctl().answerConfirmation(
        p.clientMessageId,
        ConfirmationAnswer.yes,
      );
      expect(r, SendResult.expired);
      expect(backend.repo.storedMessageCount, 1);
      expect(entries(), hasLength(1));
    });

    test('jawaban gagal pasti (503) → kartu bisa dijawab lagi', () async {
      final p = await preview();
      backend.scenario = MockScenario.chatUnavailable;
      await ctl().answerConfirmation(p.clientMessageId, ConfirmationAnswer.yes);
      expect(entries().first.confirmationAnswer, isNull);
      expect(backend.repo.confirmedActionCount, 0);
    });

    test('tidak bisa menjawab saat ada pesan aktif', () async {
      final p = await preview();
      backend.scenario = MockScenario.slowJob;
      final slow = ctl().send('lain');
      final r = await ctl().answerConfirmation(
        p.clientMessageId,
        ConfirmationAnswer.yes,
      );
      expect(r, SendResult.busy);
      await slow;
    });
  });

  group('cancel', () {
    test('menghentikan job berjalan → cancelled + outcome_unknown', () async {
      backend.scenario = MockScenario.slowJob;
      final sending = ctl().send('halo');
      // Tunggu sampai job punya jobId.
      while (entries().isEmpty ||
          entries().single.status != ChatEntryStatus.running) {
        await Future<void>.delayed(Duration.zero);
      }
      final id = entries().single.clientMessageId;
      expect(entries().single.canCancel, isTrue);
      await ctl().cancel(id);
      await sending;
      final e = entries().single;
      expect(e.status, ChatEntryStatus.cancelled);
      expect(e.outcomeUnknown, isTrue);
      expect(e.canResend, isFalse);
    });

    test('menghentikan job antre → cancelled tanpa outcome_unknown', () async {
      backend.scenario = MockScenario.slowJob;
      final sending = ctl().send('halo');
      while (entries().isEmpty || entries().single.jobId == null) {
        await Future<void>.delayed(Duration.zero);
      }
      final id = entries().single.clientMessageId;
      expect(entries().single.status, ChatEntryStatus.queued);
      await ctl().cancel(id);
      await sending;
      final e = entries().single;
      expect(e.status, ChatEntryStatus.cancelled);
      expect(e.outcomeUnknown, isFalse);
    });

    test('gagal menghentikan → notice, tombol kembali', () async {
      backend.scenario = MockScenario.slowJob;
      final sending = ctl().send('halo');
      while (entries().isEmpty || entries().single.jobId == null) {
        await Future<void>.delayed(Duration.zero);
      }
      final id = entries().single.clientMessageId;
      backend.scenario = MockScenario.networkError;
      await ctl().cancel(id);
      final e = entries().single;
      expect(e.cancelRequested, isFalse);
      expect(e.notice, contains('Gagal menghentikan'));
      backend.scenario = MockScenario.normal;
      await sending;
    });
  });

  group('riwayat', () {
    test(
      'berhalaman: 30 pesan terakhir, lalu lebih lama saat menggulir',
      () async {
        backend.scenario = MockScenario.longHistory;
        await ctl().loadHistory();
        expect(entries(), hasLength(15)); // 30 pesan = 15 giliran
        expect(meta().hasOlder, isTrue);
        expect(entries().last.replyText, 'Jawaban sintetis ke-30');
        await ctl().loadOlder();
        expect(entries(), hasLength(30));
        expect(meta().hasOlder, isFalse);
        expect(meta().loadingOlder, isFalse);
        expect(entries().first.text, 'Pertanyaan sintetis ke-1');
        // Tidak ada duplikat dan tidak ada giliran yang terpecah.
        expect(entries().map((e) => e.clientMessageId).toSet(), hasLength(30));
        expect(entries().every((e) => e.text.isNotEmpty), isTrue);
        await ctl().loadOlder(); // habis: no-op
        expect(entries(), hasLength(30));
      },
    );

    test(
      'app dibuka ulang di tengah job: jawaban muncul dari riwayat',
      () async {
        // Sesi sebelumnya mengirim pesan lalu app ditutup (job belum selesai).
        await backend.repo.submitMessage(
          const SubmitMessageRequest(
            clientMessageId: 'msg-00000000000000aa',
            text: 'pertanyaan lama',
          ),
        );
        expect(entries(), isEmpty);
        await ctl().loadHistory();
        final e = entries().single;
        expect(e.text, 'pertanyaan lama');
        expect(e.fromHistory, isTrue);
        expect(e.status, ChatEntryStatus.done);
        expect(e.replyText, contains('balasan demo'));
        expect(backend.repo.storedMessageCount, 1); // tidak dikirim ulang
      },
    );

    test(
      'job riwayat tak kunjung selesai → unknown, bukan kirim ulang',
      () async {
        backend.scenario = MockScenario.slowJob;
        await backend.repo.submitMessage(
          const SubmitMessageRequest(
            clientMessageId: 'msg-00000000000000bb',
            text: 'lambat',
          ),
        );
        await ctl().loadHistory();
        expect(entries().single.status, ChatEntryStatus.unknown);
        expect(backend.repo.storedMessageCount, 1);
      },
    );

    test('kartu konfirmasi di riwayat; yang sudah dijawab nonaktif', () async {
      backend.scenario = MockScenario.needsConfirmation;
      final a = await backend.repo.submitMessage(
        const SubmitMessageRequest(
          clientMessageId: 'msg-00000000000000cc',
          text: 'catat',
        ),
      );
      for (var i = 0; i < 4; i++) {
        await backend.repo.getJob(a.jobId);
      }
      await ctl().loadHistory();
      var e = entries().single;
      expect(e.confirmation, isNotNull);
      expect(e.canAnswerConfirmation(clock), isTrue);

      backend.scenario = MockScenario.normal;
      final y = await backend.repo.submitMessage(
        SubmitMessageRequest(
          clientMessageId: 'msg-00000000000000dd',
          text: 'ya',
          replyToMessageId: e.assistantMessageId,
        ),
      );
      for (var i = 0; i < 4; i++) {
        await backend.repo.getJob(y.jobId);
      }
      await ctl().loadHistory();
      e = entries().first;
      expect(e.confirmationAnswer, ConfirmationAnswer.yes);
      expect(e.canAnswerConfirmation(clock), isFalse);
      expect(entries(), hasLength(2));
    });

    test(
      'entri lokal aktif tidak tertimpa, tidak dobel setelah muat ulang',
      () async {
        await ctl().send('halo');
        await ctl().loadHistory();
        await ctl().loadHistory();
        expect(entries(), hasLength(1));
        expect(entries().single.clientMessageId, 'msg-demo-001');
      },
    );

    test('balasan terlambat setelah unknown muncul lewat muat ulang', () async {
      backend.scenario = MockScenario.slowJob;
      await ctl().send('halo');
      expect(entries().single.status, ChatEntryStatus.unknown);
      // Server akhirnya menyisipkan jawaban: simulasikan lewat cancel mock.
      final jobId = entries().single.jobId!;
      await backend.repo.cancelJob(jobId); // running → cancel_requested
      await backend.repo.getJob(jobId); // → cancelled + balasan terlambat
      backend.scenario = MockScenario.normal;
      await ctl().loadHistory();
      final e = entries().single;
      expect(e.clientMessageId, 'msg-demo-001');
      expect(e.replyText, contains('terlambat'));
    });

    group('F-APP-15: ack hilang tidak tampil ganda', () {
      test('riwayat memuat pesan yang ack-nya hilang → satu entri, data '
          'server dipakai, tanpa tawaran kirim ulang', () async {
        backend.scenario = MockScenario.ackLost;
        await ctl().send('halo');
        expect(entries().single.canResend, isTrue);
        backend.scenario = MockScenario.normal;
        await ctl().loadHistory();
        final e = entries().single;
        expect(e.clientMessageId, 'msg-demo-001');
        expect(e.messageId, isNotNull);
        expect(e.jobId, isNotNull);
        expect(e.canResend, isFalse);
        // Job direkonsiliasi lewat GET /jobs, bukan kirim ulang.
        expect(e.status, ChatEntryStatus.done);
        expect(e.replyText, contains('balasan demo'));
        expect(backend.repo.storedMessageCount, 1);
        await ctl().loadHistory();
        expect(entries(), hasLength(1));
      });

      test('kirim ulang lalu muat ulang tetap satu entri', () async {
        backend.scenario = MockScenario.ackLost;
        await ctl().send('halo');
        backend.scenario = MockScenario.normal;
        await ctl().resend(entries().single.clientMessageId);
        await ctl().loadHistory();
        expect(entries(), hasLength(1));
        expect(entries().single.status, ChatEntryStatus.done);
        expect(backend.repo.storedMessageCount, 1);
      });

      test(
        'gagal jaringan (tidak tersimpan) → tetap bisa kirim ulang',
        () async {
          backend.scenario = MockScenario.networkError;
          await ctl().send('halo');
          backend.scenario = MockScenario.normal;
          await ctl().loadHistory();
          final e = entries().single;
          expect(e.canResend, isTrue);
          expect(e.messageId, isNull);
        },
      );

      test('teks sama di luar jendela waktu tidak dicocokkan', () async {
        await backend.repo.submitMessage(
          const SubmitMessageRequest(
            clientMessageId: 'msg-00000000000000ee',
            text: 'halo',
          ),
        );
        clock = clock.add(const Duration(hours: 1));
        backend.scenario = MockScenario.networkError;
        await ctl().send('halo');
        backend.scenario = MockScenario.normal;
        await ctl().loadHistory();
        expect(entries(), hasLength(2));
        expect(entries().last.canResend, isTrue);
      });

      test('dua pesan identik: satu sukses, satu ack hilang → dua entri, '
          'masing-masing cocok sekali', () async {
        await ctl().send('halo');
        backend.scenario = MockScenario.ackLost;
        await ctl().send('halo');
        backend.scenario = MockScenario.normal;
        await ctl().loadHistory();
        final all = entries();
        expect(all, hasLength(2));
        expect(all.map((e) => e.clientMessageId), [
          'msg-demo-001',
          'msg-demo-002',
        ]);
        expect(all.every((e) => e.messageId != null), isTrue);
        expect(all.map((e) => e.messageId).toSet(), hasLength(2));
        expect(backend.repo.storedMessageCount, 2);
      });
    });

    test(
      'gagal memuat riwayat → pesan aman di meta, entri lokal utuh',
      () async {
        await ctl().send('halo');
        backend.scenario = MockScenario.networkError;
        await ctl().loadHistory();
        expect(meta().historyError, contains('Tidak dapat terhubung'));
        expect(entries(), hasLength(1));
      },
    );

    test('503 saat memuat riwayat → chatUnavailable', () async {
      backend.scenario = MockScenario.chatUnavailable;
      await ctl().loadHistory();
      expect(meta().chatUnavailable, isTrue);
    });
  });
}
