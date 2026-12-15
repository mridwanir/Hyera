// app-v0.3.1 L3/L4/L6: kirim berlampiran (unggah → pesan → job), Batal saat
// unggah, Kirim ulang dengan key sama, 410, kembalikan ke kotak tulis,
// polling 420 dtk, riwayat tanpa label dobel, dan pembersihan cache.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/backend/hyera_repository.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/core/backend/repository_providers.dart';
import 'package:hyera_app/core/session/session_controller.dart';
import 'package:hyera_app/features/chat/attachments/attachment_models.dart';
import 'package:hyera_app/features/chat/attachments/attachment_store.dart';
import 'package:hyera_app/features/chat/attachments/attachment_tray.dart';
import 'package:hyera_app/features/chat/domain/chat_entry.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';
import 'package:hyera_app/features/chat/presentation/chat_draft.dart';

import 'helpers/test_overrides.dart';

/// Meneruskan ke repository asli, dengan kait untuk menyisipkan kejadian.
class _Hook implements HyeraRepository {
  _Hook(this.inner);

  final HyeraRepository inner;
  Future<void> Function(int sent, int total)? onUploadProgress;
  Future<void> Function()? beforeSubmit;
  ApiFailure? submitFailure;
  final deleted = <String>[];
  final uploadKeys = <String>[];
  int jobPolls = 0;

  @override
  Future<HealthStatus> health() => inner.health();
  @override
  Future<EnrollResult> enroll(EnrollRequest request) => inner.enroll(request);
  @override
  Future<Me> me() => inner.me();
  @override
  Future<LogoutResult> logout() => inner.logout();
  @override
  Future<JobAccepted> submitMessage(SubmitMessageRequest request) async {
    await beforeSubmit?.call();
    final failure = submitFailure;
    if (failure != null) throw failure;
    return inner.submitMessage(request);
  }

  @override
  Future<Job> getJob(String jobId) {
    jobPolls++;
    return inner.getJob(jobId);
  }

  @override
  Future<CancelResult> cancelJob(String jobId) => inner.cancelJob(jobId);
  @override
  Future<MessagePage> listMessages({int limit = 30, String? before}) =>
      inner.listMessages(limit: limit, before: before);

  @override
  Future<UploadedFile> uploadFile({
    required String idempotencyKey,
    required UploadSource source,
    void Function(int sent, int total)? onProgress,
    UploadCancelToken? cancel,
  }) {
    uploadKeys.add(idempotencyKey);
    return inner.uploadFile(
      idempotencyKey: idempotencyKey,
      source: source,
      cancel: cancel,
      onProgress: (s, t) {
        onProgress?.call(s, t);
        unawaited(onUploadProgress?.call(s, t));
      },
    );
  }

  @override
  Future<void> deleteUpload(String uploadId) {
    deleted.add(uploadId);
    return inner.deleteUpload(uploadId);
  }
}

void main() {
  late Directory tmp;
  late AttachmentStore store;
  late TestBackend backend;
  late _Hook hook;
  late ProviderContainer c;

  Future<void> boot({PollPolicy? policy}) async {
    tmp = Directory.systemTemp.createTempSync('hyera_l3_test');
    store = AttachmentStore(root: Directory('${tmp.path}/hyera_attachments'));
    backend = TestBackend(
      attachments: true,
      now: () => DateTime.utc(2026, 12, 15, 10),
      policy:
          policy ??
          const PollPolicy(
            initialDelay: Duration.zero,
            maxDelay: Duration.zero,
            maxAttempts: 8,
          ),
    );
    await backend.signIn();
    hook = _Hook(backend.repo);
    c = ProviderContainer(
      overrides: [
        baseRepositoryProvider.overrideWithValue(hook),
        ...backend.overrides.skip(1),
        attachmentStoreProvider.overrideWithValue(store),
        uploadLimitsProvider.overrideWithValue(UploadLimits.fallback),
      ],
    );
    final dir = tmp;
    addTearDown(() {
      c.dispose();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
  }

  setUp(boot);

  ChatController ctl() => c.read(chatControllerProvider.notifier);
  List<ChatEntry> entries() => c.read(chatControllerProvider);

  /// Berkas sintetis yang sudah "dipilih" (di folder milik store).
  Future<List<PickedAttachment>> pick(List<(String, List<int>)> files) async {
    final cache = Directory('${tmp.path}/plugin')..createSync(recursive: true);
    final raws = <RawPick>[];
    for (final (name, bytes) in files) {
      final f = File('${cache.path}/$name')..writeAsBytesSync(bytes);
      raws.add(RawPick(path: f.path, name: name, size: bytes.length));
    }
    final v = await store.vet(raws, UploadLimits.fallback);
    expect(v.rejected, isEmpty);
    return v.accepted;
  }

  final pdf = '%PDF-1.7 sintetis'.codeUnits;
  final jpg = [0xFF, 0xD8, 0xFF, 0xE0, ...List.filled(40, 1)];

  group('kirim berlampiran', () {
    test(
      'PDF tanpa teks: unggah → 202 → job selesai; salinan lokal dihapus',
      () async {
        final items = await pick([('Laporan Contoh.pdf', pdf)]);
        expect(await store.fileCount(), 1);
        expect(await ctl().send('', attachments: items), SendResult.sent);
        final e = entries().single;
        expect(e.status, ChatEntryStatus.done);
        expect(e.text, isEmpty);
        expect(e.attachments.single.name, 'Laporan Contoh.pdf');
        expect(e.attachments.single.uploadId, isNotNull);
        expect(e.attachments.single.localPath, isNull); // dihapus sesudah 202
        expect(e.upload, isNull);
        expect(await store.fileCount(), 0);
        expect(backend.repo.storedUploadCount, 1);
        // Server menerima lampiran milik pesan ini.
        final page = await backend.repo.listMessages();
        expect(page.items.last.attachments.single.name, 'Laporan Contoh.pdf');
      },
    );

    test('album 3 foto + teks: tiga unggah berurutan, satu pesan', () async {
      final items = await pick([
        for (var i = 0; i < 3; i++) ('foto$i.jpg', jpg),
      ]);
      final progress = <UploadProgress?>[];
      c.listen(chatControllerProvider, (_, next) {
        if (next.isNotEmpty) progress.add(next.last.upload);
      });
      await ctl().send('Foto kemarin', attachments: items);
      expect(backend.repo.storedUploadCount, 3);
      expect(backend.repo.storedMessageCount, 1);
      final seen = progress.whereType<UploadProgress>().map((p) => p.current);
      expect(seen.toSet(), containsAll([1, 2, 3])); // "n dari 3"
      expect(entries().single.attachments, hasLength(3));
    });

    test('Kirim butuh teks ATAU lampiran: kosong ditolak', () async {
      expect(await ctl().send('  '), SendResult.empty);
      expect(entries(), isEmpty);
    });

    test(
      'ditolak di client (terlalu panjang): salinan lokal tidak tertinggal',
      () async {
        final items = await pick([('a.pdf', pdf)]);
        expect(
          await ctl().send('a' * 4001, attachments: items),
          SendResult.tooLong,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(await store.fileCount(), 0);
      },
    );

    test('lampiran tidak pernah menjawab konfirmasi', () async {
      backend.scenario = MockScenario.needsConfirmation;
      await ctl().send('catat pengeluaran');
      final card = entries().single;
      expect(card.confirmation, isNotNull);
      final items = await pick([('a.pdf', pdf)]);
      await ctl().send(
        'ya',
        replyToMessageId: card.assistantMessageId,
        attachments: items,
      );
      expect(backend.repo.confirmedActionCount, 0);
    });
  });

  group('gagal sebelum 202', () {
    test('jaringan putus saat unggah → Kirim ulang dengan key SAMA', () async {
      backend.scenario = MockScenario.networkError;
      final items = await pick([('a.pdf', pdf)]);
      await ctl().send('', attachments: items);
      var e = entries().single;
      expect(e.status, ChatEntryStatus.error);
      expect(e.canResend, isTrue);
      expect(e.errorCode, ApiErrorCode.networkUnavailable);
      expect(e.displayStatus, MessageDisplayStatus.sendFailed);
      expect(e.upload, isNull);
      // Salinan lokal tetap ada untuk Kirim ulang.
      expect(await store.fileCount(), 1);
      final key = e.attachments.single.uploadKey;

      backend.scenario = MockScenario.normal;
      await ctl().resend(e.clientMessageId);
      e = entries().single;
      expect(e.status, ChatEntryStatus.done);
      expect(hook.uploadKeys, [key, key]); // percobaan pertama + Kirim ulang
      expect(backend.repo.storedUploadCount, 1);
      expect(await store.fileCount(), 0);
    });

    test(
      'jawaban unggah hilang (timeout): Kirim ulang tidak menggandakan',
      () async {
        backend.scenario = MockScenario.ackLost;
        final items = await pick([('a.pdf', pdf)]);
        await ctl().send('', attachments: items);
        var e = entries().single;
        expect(e.canResend, isTrue);
        expect(backend.repo.storedUploadCount, 1); // sudah tersimpan di server
        backend.scenario = MockScenario.normal;
        await ctl().resend(e.clientMessageId);
        e = entries().single;
        expect(e.status, ChatEntryStatus.done);
        expect(backend.repo.storedUploadCount, 1);
        expect(hook.uploadKeys.toSet(), hasLength(1)); // key sama dua kali
        expect(hook.uploadKeys, hasLength(2));
      },
    );

    test(
      'titipan kedaluwarsa (410): tanpa Kirim ulang, salinan dihapus',
      () async {
        hook.beforeSubmit = () async {
          for (final a in entries().single.attachments) {
            backend.repo.expireUpload(a.uploadId!);
          }
        };
        final items = await pick([('a.pdf', pdf)]);
        await ctl().send('Tolong baca', attachments: items);
        final e = entries().single;
        expect(e.status, ChatEntryStatus.error);
        expect(e.canResend, isFalse);
        expect(e.errorCode, ApiErrorCode.uploadExpired);
        expect(e.errorMessage, attachmentGoneMessage);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(await store.fileCount(), 0);

        // "Kembalikan ke kotak tulis": teks kembali, lampiran harus dipilih lagi.
        await ctl().returnToComposer(e.clientMessageId);
        expect(entries(), isEmpty);
        expect(c.read(chatDraftProvider).text, 'Tolong baca');
        expect(c.read(attachmentTrayProvider), isEmpty);
      },
    );

    test('ditolak server (422): lampiran kembali ke baki dengan key baru, '
        'titipan dibuang', () async {
      hook.submitFailure = ApiFailure.fromHttpError(422, {
        'code': 'invalid_request',
        'safe_message': 'Permintaan tidak valid.',
        'retryable': false,
      });
      final items = await pick([('a.pdf', pdf)]);
      await ctl().send('Isi pesan', attachments: items);
      final e = entries().single;
      expect(e.canResend, isFalse);
      expect(e.displayStatus, MessageDisplayStatus.sendFailed);
      final firstKey = e.attachments.single.uploadKey;
      final uploadId = e.attachments.single.uploadId!;

      await ctl().returnToComposer(e.clientMessageId);
      expect(entries(), isEmpty);
      expect(c.read(chatDraftProvider).text, 'Isi pesan');
      final restored = c.read(attachmentTrayProvider);
      expect(restored.single.name, 'a.pdf');
      expect(File(restored.single.path).existsSync(), isTrue);
      expect(hook.deleted, [uploadId]);
      expect(backend.repo.storedUploadCount, 0); // titipan dibuang

      // Dikirim lagi → pesan baru dengan key unggah baru (R15).
      hook.submitFailure = null;
      await ctl().send(
        'Isi pesan',
        attachments: c.read(attachmentTrayProvider.notifier).takeForSend(),
      );
      expect(entries().single.attachments.single.uploadKey, isNot(firstKey));
    });

    test(
      'berkas lokal hilang sebelum diunggah → pilih lagi, tanpa Kirim ulang',
      () async {
        final items = await pick([('a.pdf', pdf)]);
        File(items.single.path).deleteSync();
        await ctl().send('', attachments: items);
        final e = entries().single;
        expect(e.status, ChatEntryStatus.error);
        expect(e.canResend, isFalse);
        expect(e.errorMessage, attachmentGoneMessage);
        expect(hook.uploadKeys, isEmpty);
      },
    );
  });

  group('Batal saat mengunggah', () {
    test(
      'tidak terkirim; teks dan lampiran kembali; titipan sampai dibuang',
      () async {
        // File besar agar unggah terjadi dalam beberapa potongan (64 KB).
        final big = [...pdf, ...List.filled(300 * 1024, 7)];
        final items = await pick([('besar.pdf', big)]);
        var cancelled = false;
        hook.onUploadProgress = (sent, total) async {
          if (!cancelled && sent > 0) {
            cancelled = true;
            final id = entries().single.clientMessageId;
            await ctl().cancelUpload(id);
          }
        };
        c.read(chatDraftProvider).clear();
        final result = await ctl().send('Cek ini', attachments: items);
        expect(result, SendResult.sent);
        expect(cancelled, isTrue);
        expect(entries(), isEmpty); // tidak jadi dikirim
        expect(backend.repo.storedMessageCount, 0);
        expect(backend.repo.storedUploadCount, 0); // tidak ada titipan tersisa
        expect(c.read(chatDraftProvider).text, 'Cek ini');
        final tray = c.read(attachmentTrayProvider);
        expect(tray.single.name, 'besar.pdf');
        expect(File(tray.single.path).existsSync(), isTrue);
      },
    );

    test('Batal hanya ada selama berkas masih diunggah', () async {
      final items = await pick([('a.pdf', pdf)]);
      await ctl().send('', attachments: items);
      final e = entries().single;
      expect(e.canCancelUpload, isFalse); // sudah 202
      await ctl().cancelUpload(e.clientMessageId); // tidak berefek
      expect(entries(), hasLength(1));
    });
  });

  group('polling job berlampiran (R6)', () {
    PollPolicy policy() => const PollPolicy(
      initialDelay: Duration(milliseconds: 4),
      maxDelay: Duration(milliseconds: 4),
      maxTotalWait: Duration(milliseconds: 40),
      maxTotalWaitWithAttachments: Duration(milliseconds: 400),
    );

    test('job teks berhenti di batas lama, job berlampiran memakai batas '
        '420 dtk', () async {
      await boot(policy: policy());
      backend.scenario = MockScenario.slowJob;
      await ctl().send('teks saja');
      final textPolls = hook.jobPolls;
      expect(entries().single.status, ChatEntryStatus.unknown);

      hook.jobPolls = 0;
      final items = await pick([('a.pdf', pdf)]);
      await ctl().send('', attachments: items);
      expect(entries().last.status, ChatEntryStatus.unknown);
      expect(hook.jobPolls, greaterThan(textPolls * 3));
    });

    test('batas bawaan: 200 dtk teks, 420 dtk berlampiran', () {
      const p = PollPolicy();
      expect(p.maxTotalWait, const Duration(seconds: 200));
      expect(p.maxTotalWaitWithAttachments, const Duration(seconds: 420));
    });
  });

  group('riwayat dan sesi', () {
    test(
      'riwayat memuat lampiran dari metadata; label R5 tidak tampil dobel',
      () async {
        final items = await pick([
          for (var i = 0; i < 2; i++) ('foto$i.jpg', jpg),
        ]);
        await ctl().send('', attachments: items);
        await ctl().send('Pesan biasa');

        // Aplikasi dibuka ulang: provider baru, data dari server.
        final fresh = ProviderContainer(
          overrides: [
            baseRepositoryProvider.overrideWithValue(backend.repo),
            ...backend.overrides.skip(1),
            attachmentStoreProvider.overrideWithValue(store),
          ],
        );
        addTearDown(fresh.dispose);
        await fresh.read(chatControllerProvider.notifier).loadHistory();
        final list = fresh.read(chatControllerProvider);
        final withFiles = list.firstWhere((e) => e.hasAttachments);
        expect(withFiles.text, isEmpty); // "Lampiran (2 gambar)" disembunyikan
        expect(withFiles.attachments.map((a) => a.name), [
          'foto0.jpg',
          'foto1.jpg',
        ]);
        expect(
          withFiles.attachments.first.localPath,
          isNull,
        ); // tanpa thumbnail
        expect(withFiles.fromHistory, isTrue);
        expect(list.last.text, 'Pesan biasa');
        expect(list.last.attachments, isEmpty);
      },
    );

    test('teks pengguna yang kebetulan mirip label tetap tampil bila ada '
        'teks asli', () async {
      final items = await pick([('a.pdf', pdf)]);
      await ctl().send('Mohon dibaca', attachments: items);
      final fresh = ProviderContainer(
        overrides: [
          baseRepositoryProvider.overrideWithValue(backend.repo),
          ...backend.overrides.skip(1),
          attachmentStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(fresh.dispose);
      await fresh.read(chatControllerProvider.notifier).loadHistory();
      expect(fresh.read(chatControllerProvider).first.text, 'Mohon dibaca');
    });

    test(
      'Keluar (sesi berakhir): salinan lokal, pesan, dan baki dibersihkan',
      () async {
        c.read(sessionProvider);
        await Future<void>.delayed(Duration.zero);
        expect(c.read(sessionProvider).status, SessionStatus.signedIn);
        backend.scenario = MockScenario.networkError;
        final failed = await pick([('b.pdf', pdf)]);
        await ctl().send('', attachments: failed); // gagal, salinan masih ada
        await c
            .read(attachmentTrayProvider.notifier)
            .restore(await pick([('c.pdf', pdf)]));
        expect(await store.fileCount(), 2);

        backend.scenario = MockScenario.normal;
        await c.read(sessionProvider.notifier).logout();
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(c.read(sessionProvider).status, SessionStatus.signedOut);
        expect(entries(), isEmpty);
        expect(c.read(attachmentTrayProvider), isEmpty);
        expect(await store.fileCount(), 0);
      },
    );
  });
}
