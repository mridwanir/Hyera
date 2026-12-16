import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/api/dio_client.dart';
import 'package:hyera_app/core/api/ids.dart';
import 'package:hyera_app/core/api/token_store.dart';
import 'package:hyera_app/core/backend/http_hyera_repository.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/core/config/app_config.dart';

import 'helpers/fake_server_adapter.dart';
import 'helpers/test_overrides.dart';

/// Adapter yang membaca aliran unggahan (agar progres dio berjalan) dan
/// mencatat byte yang sampai.
class _UploadAdapter implements HttpClientAdapter {
  _UploadAdapter(this.reply);

  final FakeReply Function(RequestOptions) reply;
  final requests = <RequestOptions>[];
  final bodies = <List<int>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final received = <int>[];
    if (requestStream != null) {
      await for (final c in requestStream) {
        received.addAll(c);
      }
    }
    bodies.add(received);
    final r = reply(options);
    return ResponseBody.fromString(
      r.body,
      r.status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

HttpHyeraRepository _http(HttpClientAdapter adapter) {
  final tokens = InMemoryTokenStore()
    ..writeAccessToken('hyera_tokenUjiSintetis');
  return HttpHyeraRepository(
    buildHyeraDio(
      const AppConfig(apiBaseUrl: 'https://gw.example.test'),
      tokenStore: tokens,
      adapter: adapter,
    ),
  );
}

UploadSource _source(
  List<int> bytes, {
  String name = 'Laporan Contoh.pdf',
  String mime = 'application/pdf',
  int? durationMs,
}) => UploadSource(
  name: name,
  mime: mime,
  size: bytes.length,
  durationMs: durationMs,
  open: () => Stream.fromIterable([
    for (var i = 0; i < bytes.length; i += 1024)
      Uint8List.fromList(
        bytes.sublist(i, i + 1024 > bytes.length ? bytes.length : i + 1024),
      ),
  ]),
);

TypeMatcher<ApiFailure> _failure(String code) =>
    isA<ApiFailure>().having((f) => f.code, 'code', code);

void main() {
  group('model', () {
    test('me: limits dan voice_notes dibaca dari server', () {
      final me = Me.fromJson(
        jsonDecode(fixture('me_v03.json')) as Map<String, Object?>,
      );
      expect(me.capabilities.attachments, isTrue);
      expect(me.capabilities.voiceNotes, isTrue);
      expect(me.limits.maxUploadBytes, 20971520);
      expect(me.limits.maxImagesPerMessage, 5);
    });

    test('me lama tanpa limits/voice_notes: cadangan, bukan error', () {
      final me = Me.fromJson(
        jsonDecode(fixture('me_ok.json')) as Map<String, Object?>,
      );
      expect(me.capabilities.voiceNotes, isFalse);
      expect(me.limits.maxUploadBytes, UploadLimits.fallback.maxUploadBytes);
      expect(me.limits.maxImagesPerMessage, 5);
    });

    test('me: limits rusak → invalid_response', () {
      final json = jsonDecode(fixture('me_v03.json')) as Map<String, Object?>;
      json['limits'] = {
        'max_upload_bytes': 'besar',
        'max_images_per_message': 5,
      };
      expect(() => Me.fromJson(json), throwsA(_failure('invalid_response')));
      json['limits'] = {'max_upload_bytes': 0, 'max_images_per_message': 5};
      expect(() => Me.fromJson(json), throwsA(_failure('invalid_response')));
    });

    test('UploadedFile.fromJson', () {
      final u = UploadedFile.fromJson(
        jsonDecode(fixture('v1_upload_created.json')) as Map<String, Object?>,
      );
      expect(u.uploadId, '44444444-4444-4444-8444-444444444444');
      expect(u.kind, AttachmentKind.pdf);
      expect(u.size, 1234);
      expect(u.expiresAt.isUtc, isTrue);
    });

    test('UploadedFile: field hilang → invalid_response', () {
      final json =
          jsonDecode(fixture('v1_upload_created.json')) as Map<String, Object?>
            ..remove('upload_id');
      expect(
        () => UploadedFile.fromJson(json),
        throwsA(_failure('invalid_response')),
      );
    });

    test('riwayat: lampiran, durasi, transkrip; pesan lama tanpa lampiran', () {
      final page = MessagePage.fromJson(
        jsonDecode(fixture('v1_history_attachments.json'))
            as Map<String, Object?>,
      );
      final images = page.items[0];
      expect(images.attachments.map((a) => a.name), [
        'foto-1.jpg',
        'foto-2.png',
      ]);
      expect(images.attachments.first.kind, AttachmentKind.image);
      expect(images.text, 'Lampiran (2 gambar)'); // label R5 apa adanya
      final voice = page.items[1].attachments.single;
      expect(voice.durationMs, 42000);
      expect(voice.transcript, 'halo sintetis');
      expect(page.items[2].attachments, isEmpty);
    });

    test('kind tak dikenal → other; attachments bukan daftar → error', () {
      final json =
          jsonDecode(fixture('v1_history_attachments.json'))
              as Map<String, Object?>;
      final items = json['items']! as List<Object?>;
      ((items[0]! as Map<String, Object?>)['attachments']! as List<Object?>)
          .first = {
        'kind': 'hologram',
        'name': 'x',
        'size': 1,
        'mime': 'x/y',
      };
      expect(
        MessagePage.fromJson(json).items[0].attachments.first.kind,
        AttachmentKind.other,
      );
      (items[0]! as Map<String, Object?>)['attachments'] = 'rusak';
      expect(
        () => MessagePage.fromJson(json),
        throwsA(_failure('invalid_response')),
      );
    });

    test('job membawa metadata lampiran (R13)', () {
      final job = Job.fromJson(
        jsonDecode(fixture('v1_job_succeeded_attachments.json'))
            as Map<String, Object?>,
      );
      expect(job.attachments.single.kind, AttachmentKind.pdf);
      final plain = Job.fromJson(
        jsonDecode(fixture('v1_job_succeeded.json')) as Map<String, Object?>,
      );
      expect(plain.attachments, isEmpty);
    });

    test('SubmitMessageRequest: pesan teks tidak berubah (R9)', () {
      const r = SubmitMessageRequest(clientMessageId: 'msg-1', text: 'halo');
      expect(r.type, 'text');
      expect(r.toJson().containsKey('attachments'), isFalse);
      expect(r.toJson()['type'], 'text');
    });

    test(
      'SubmitMessageRequest: lampiran → type attachment, text boleh kosong',
      () {
        const r = SubmitMessageRequest(
          clientMessageId: 'msg-1',
          text: '',
          attachmentIds: ['a', 'b'],
        );
        expect(r.toJson()['type'], 'attachment');
        expect(r.toJson()['attachments'], ['a', 'b']);
        expect(r.toJson()['text'], '');
      },
    );

    test('newUploadKey memenuhi pola gateway dan selalu baru', () {
      final re = RegExp(r'^[A-Za-z0-9_-]{8,64}$');
      final keys = {for (var i = 0; i < 20; i++) newUploadKey()};
      expect(keys, hasLength(20));
      expect(keys.every(re.hasMatch), isTrue);
    });
  });

  group('HttpHyeraRepository: unggah', () {
    test('byte mentah, header kontrak, progres byte nyata', () async {
      final adapter = _UploadAdapter(
        (_) => FakeReply(201, fixture('v1_upload_created.json')),
      );
      final repo = _http(adapter);
      final bytes = List<int>.generate(3000, (i) => i % 251);
      final progress = <(int, int)>[];
      final result = await repo.uploadFile(
        idempotencyKey: 'upl-0123456789ab',
        source: _source(bytes, name: 'Laporan Bulan Ini é.pdf'),
        onProgress: (s, t) => progress.add((s, t)),
      );
      expect(result.uploadId, '44444444-4444-4444-8444-444444444444');
      final req = adapter.requests.single;
      expect(req.method, 'POST');
      expect(req.path, '/api/v1/uploads');
      expect(req.headers['Content-Type'], 'application/pdf');
      expect(req.headers['Content-Length'], 3000);
      expect(req.headers['Idempotency-Key'], 'upl-0123456789ab');
      expect(
        Uri.decodeComponent(req.headers['X-Upload-Name'] as String),
        'Laporan Bulan Ini é.pdf',
      );
      expect(req.headers['X-Upload-Name'], isNot(contains(' ')));
      expect(req.headers['Authorization'], 'Bearer hyera_tokenUjiSintetis');
      expect(req.headers.containsKey('X-Audio-Duration-Ms'), isFalse);
      expect(adapter.bodies.single, bytes);
      // Progres naik monoton sampai total.
      expect(progress, isNotEmpty);
      expect(progress.last, (3000, 3000));
      for (var i = 1; i < progress.length; i++) {
        expect(progress[i].$1, greaterThanOrEqualTo(progress[i - 1].$1));
      }
      // Batas waktu kirim ≥ 120 dtk (brief §3).
      expect(
        req.sendTimeout,
        greaterThanOrEqualTo(const Duration(seconds: 120)),
      );
    });

    test('audio membawa X-Audio-Duration-Ms', () async {
      final adapter = _UploadAdapter(
        (_) => FakeReply(201, fixture('v1_upload_created.json')),
      );
      await _http(adapter).uploadFile(
        idempotencyKey: 'upl-0123456789ab',
        source: _source(
          [1, 2, 3],
          name: 'rekaman.m4a',
          mime: 'audio/mp4',
          durationMs: 42000,
        ),
      );
      expect(adapter.requests.single.headers['X-Audio-Duration-Ms'], 42000);
    });

    for (final c in [
      (
        415,
        'v1_error_415_unsupported_media_type.json',
        'unsupported_media_type',
      ),
      (503, 'v1_error_503_uploads_unavailable.json', 'uploads_unavailable'),
      (413, 'v1_error_413_payload_too_large.json', 'payload_too_large'),
    ]) {
      test(
        'unggah ditolak ${c.$1} → ${c.$3}, safe_message server dipakai',
        () async {
          final adapter = _UploadAdapter((_) => FakeReply(c.$1, fixture(c.$2)));
          await expectLater(
            _http(adapter).uploadFile(
              idempotencyKey: 'upl-0123456789ab',
              source: _source([1]),
            ),
            throwsA(_failure(c.$3).having((f) => f.httpStatus, 'status', c.$1)),
          );
        },
      );
    }

    test('uploads_unavailable boleh dicoba lagi; unsupported tidak', () {
      expect(
        ApiFailure.fromCode(ApiErrorCode.uploadsUnavailable).retryable,
        isTrue,
      );
      expect(
        ApiFailure.fromCode(ApiErrorCode.unsupportedMediaType).retryable,
        isFalse,
      );
    });

    test(
      'Batal: UploadCancelToken menghentikan unggahan → cancelled',
      () async {
        final gate = Completer<void>();
        final adapter = _HangingAdapter(gate);
        final cancel = UploadCancelToken();
        final future = _http(adapter).uploadFile(
          idempotencyKey: 'upl-0123456789ab',
          source: _source([1, 2, 3]),
          cancel: cancel,
        );
        await adapter.started.future;
        cancel.cancel();
        await expectLater(future, throwsA(_failure('cancelled')));
        gate.complete();
      },
    );

    test(
      'jaringan putus saat unggah → network_unavailable (boleh kirim ulang)',
      () async {
        final adapter = _ThrowingAdapter();
        await expectLater(
          _http(adapter).uploadFile(
            idempotencyKey: 'upl-0123456789ab',
            source: _source([1]),
          ),
          throwsA(
            _failure(
              'network_unavailable',
            ).having((f) => f.retryable, 'r', true),
          ),
        );
      },
    );
  });

  group('HttpHyeraRepository: pesan dan buang titipan', () {
    test(
      'submitMessage membawa attachments dan Idempotency-Key pesan',
      () async {
        final adapter = _UploadAdapter(
          (_) => FakeReply(202, fixture('v1_message_accepted.json')),
        );
        await _http(adapter).submitMessage(
          const SubmitMessageRequest(
            clientMessageId: 'msg-abcdef12',
            text: '',
            attachmentIds: ['44444444-4444-4444-8444-444444444444'],
          ),
        );
        final req = adapter.requests.single;
        expect(req.headers['Idempotency-Key'], 'msg-abcdef12');
        final body = jsonDecode(utf8.decode(adapter.bodies.single)) as Map;
        expect(body['type'], 'attachment');
        expect(body['attachments'], ['44444444-4444-4444-8444-444444444444']);
      },
    );

    test(
      '410 upload_expired dan 409 upload_attached dipetakan, tanpa retry',
      () async {
        for (final c in [
          (410, 'v1_error_410_upload_expired.json', 'upload_expired'),
          (409, 'v1_error_409_upload_attached.json', 'upload_attached'),
        ]) {
          final adapter = _UploadAdapter((_) => FakeReply(c.$1, fixture(c.$2)));
          await expectLater(
            _http(adapter).submitMessage(
              const SubmitMessageRequest(
                clientMessageId: 'msg-abcdef12',
                text: 'x',
                attachmentIds: ['44444444-4444-4444-8444-444444444444'],
              ),
            ),
            throwsA(_failure(c.$3).having((f) => f.retryable, 'retry', false)),
          );
        }
      },
    );

    test('410 tanpa body tetap dipetakan ke upload_expired', () {
      expect(ApiFailure.fromHttpError(410, null).code, 'upload_expired');
    });

    test('deleteUpload: DELETE /uploads/{id}, 204 tanpa body', () async {
      final adapter = _UploadAdapter((_) => const FakeReply(204, ''));
      await _http(adapter).deleteUpload('44444444-4444-4444-8444-444444444444');
      final req = adapter.requests.single;
      expect(req.method, 'DELETE');
      expect(req.path, '/api/v1/uploads/44444444-4444-4444-8444-444444444444');
      expect(req.headers['Authorization'], startsWith('Bearer '));
    });

    test('deleteUpload: 409 dan 404 menjadi ApiFailure', () async {
      final a409 = _UploadAdapter(
        (_) => FakeReply(409, fixture('v1_error_409_upload_attached.json')),
      );
      await expectLater(
        _http(a409).deleteUpload('44444444-4444-4444-8444-444444444444'),
        throwsA(_failure('upload_attached')),
      );
      final a404 = _UploadAdapter((_) => const FakeReply(404, ''));
      await expectLater(
        _http(a404).deleteUpload('44444444-4444-4444-8444-444444444444'),
        throwsA(_failure('not_found')),
      );
    });
  });

  group('MockHyeraRepository: lampiran', () {
    late TestBackend backend;

    setUp(() async {
      backend = TestBackend(attachments: true);
      await backend.signIn();
    });

    test('me: attachments menyala, limits dari mock', () async {
      final me = await backend.repo.me();
      expect(me.capabilities.attachments, isTrue);
      expect(me.limits.maxImagesPerMessage, 5);
    });

    test('bawaan produksi: attachments mati, unggah ditolak 503', () async {
      final off = TestBackend();
      await off.signIn();
      expect((await off.repo.me()).capabilities.attachments, isFalse);
      await expectLater(
        off.repo.uploadFile(
          idempotencyKey: 'upl-0123456789ab',
          source: _source([1]),
        ),
        throwsA(_failure('uploads_unavailable')),
      );
    });

    test(
      'unggah → kirim → riwayat berlabel R5 + metadata; job membawanya',
      () async {
        final bytes = List<int>.filled(2500, 7);
        final progress = <int>[];
        final up = await backend.repo.uploadFile(
          idempotencyKey: newUploadKey(),
          source: _source(bytes),
          onProgress: (s, _) => progress.add(s),
        );
        expect(progress.last, 2500);
        expect(up.kind, AttachmentKind.pdf);
        final accepted = await backend.repo.submitMessage(
          SubmitMessageRequest(
            clientMessageId: backend.nextId(),
            text: '',
            attachmentIds: [up.uploadId],
          ),
        );
        final job = await backend.repo.getJob(accepted.jobId);
        expect(job.attachments.single.name, 'Laporan Contoh.pdf');
        final page = await backend.repo.listMessages();
        final mine = page.items.firstWhere((m) => m.role == MessageRole.user);
        expect(mine.text, 'Lampiran: PDF');
        expect(mine.attachments.single.size, 2500);
      },
    );

    test('Kirim ulang unggah dengan key sama → upload_id sama', () async {
      final key = newUploadKey();
      final a = await backend.repo.uploadFile(
        idempotencyKey: key,
        source: _source([1, 2, 3]),
      );
      final b = await backend.repo.uploadFile(
        idempotencyKey: key,
        source: _source([1, 2, 3]),
      );
      expect(b.uploadId, a.uploadId);
      expect(backend.repo.storedUploadCount, 1);
      await expectLater(
        backend.repo.uploadFile(
          idempotencyKey: key,
          source: _source([1, 2, 3, 4]),
        ),
        throwsA(_failure('idempotency_conflict')),
      );
    });

    test('lebih dari batas ukuran → 413; jenis asing → 415', () async {
      final big = UploadSource(
        name: 'besar.pdf',
        mime: 'application/pdf',
        size: backend.repo.limits.maxUploadBytes + 1,
        open: () => const Stream.empty(),
      );
      await expectLater(
        backend.repo.uploadFile(idempotencyKey: newUploadKey(), source: big),
        throwsA(_failure('payload_too_large')),
      );
      await expectLater(
        backend.repo.uploadFile(
          idempotencyKey: newUploadKey(),
          source: _source([1], name: 'a.zip', mime: 'application/zip'),
        ),
        throwsA(_failure('unsupported_media_type')),
      );
    });

    test('Batal di tengah unggah: tidak ada titipan tersimpan', () async {
      final cancel = UploadCancelToken();
      final future = backend.repo.uploadFile(
        idempotencyKey: newUploadKey(),
        source: _source(List.filled(5000, 1)),
        onProgress: (s, _) {
          if (s >= 2048) cancel.cancel();
        },
        cancel: cancel,
      );
      await expectLater(future, throwsA(_failure('cancelled')));
      expect(backend.repo.storedUploadCount, 0);
    });

    test(
      'aturan satu pesan: 1 dokumen ATAU 1–5 foto; campuran ditolak (422)',
      () async {
        Future<String> up(String name, String mime) async =>
            (await backend.repo.uploadFile(
              idempotencyKey: newUploadKey(),
              source: _source([1, 2], name: name, mime: mime),
            )).uploadId;
        final pdf1 = await up('a.pdf', 'application/pdf');
        final pdf2 = await up('b.pdf', 'application/pdf');
        final img = await up('c.jpg', 'image/jpeg');
        for (final ids in [
          [pdf1, pdf2],
          [pdf1, img],
        ]) {
          await expectLater(
            backend.repo.submitMessage(
              SubmitMessageRequest(
                clientMessageId: backend.nextId(),
                text: 'x',
                attachmentIds: ids,
              ),
            ),
            throwsA(_failure('invalid_request')),
          );
        }
        // Enam foto ditolak, lima diterima.
        final photos = [
          for (var i = 0; i < 6; i++) await up('f$i.png', 'image/png'),
        ];
        await expectLater(
          backend.repo.submitMessage(
            SubmitMessageRequest(
              clientMessageId: backend.nextId(),
              text: '',
              attachmentIds: photos,
            ),
          ),
          throwsA(_failure('invalid_request')),
        );
        final ok = await backend.repo.submitMessage(
          SubmitMessageRequest(
            clientMessageId: backend.nextId(),
            text: '',
            attachmentIds: photos.take(5).toList(),
          ),
        );
        expect(ok.jobId, isNotEmpty);
        final mine = (await backend.repo.listMessages()).items.firstWhere(
          (m) => m.role == MessageRole.user,
        );
        expect(mine.text, 'Lampiran (5 gambar)');
      },
    );

    test('titipan kedaluwarsa → 410; dipakai lagi → 409', () async {
      final up = await backend.repo.uploadFile(
        idempotencyKey: newUploadKey(),
        source: _source([1]),
      );
      backend.repo.expireUpload(up.uploadId);
      await expectLater(
        backend.repo.submitMessage(
          SubmitMessageRequest(
            clientMessageId: backend.nextId(),
            text: 'x',
            attachmentIds: [up.uploadId],
          ),
        ),
        throwsA(
          _failure('upload_expired').having((f) => f.httpStatus, 's', 410),
        ),
      );
      final fresh = await backend.repo.uploadFile(
        idempotencyKey: newUploadKey(),
        source: _source([1]),
      );
      await backend.repo.submitMessage(
        SubmitMessageRequest(
          clientMessageId: backend.nextId(),
          text: 'x',
          attachmentIds: [fresh.uploadId],
        ),
      );
      await expectLater(
        backend.repo.submitMessage(
          SubmitMessageRequest(
            clientMessageId: backend.nextId(),
            text: 'y',
            attachmentIds: [fresh.uploadId],
          ),
        ),
        throwsA(_failure('upload_attached')),
      );
      await expectLater(
        backend.repo.deleteUpload(fresh.uploadId),
        throwsA(_failure('upload_attached')),
      );
    });

    test(
      'deleteUpload: membuang titipan, idempoten, tak dikenal → 404',
      () async {
        final up = await backend.repo.uploadFile(
          idempotencyKey: newUploadKey(),
          source: _source([1]),
        );
        await backend.repo.deleteUpload(up.uploadId);
        expect(backend.repo.storedUploadCount, 0);
        await backend.repo.deleteUpload(up.uploadId); // 204 lagi
        await expectLater(
          backend.repo.deleteUpload('upload-tidak-dikenal'),
          throwsA(_failure('not_found')),
        );
      },
    );

    test(
      'teks "ya" bersama lampiran tidak pernah menjawab konfirmasi',
      () async {
        backend.scenario = MockScenario.needsConfirmation;
        final first = await backend.repo.submitMessage(
          SubmitMessageRequest(
            clientMessageId: backend.nextId(),
            text: 'catat',
          ),
        );
        Job job;
        do {
          job = await backend.repo.getJob(first.jobId);
        } while (!job.status.stopsPolling);
        expect(job.status, JobStatus.awaitingConfirmation);
        final up = await backend.repo.uploadFile(
          idempotencyKey: newUploadKey(),
          source: _source([1]),
        );
        final answer = await backend.repo.submitMessage(
          SubmitMessageRequest(
            clientMessageId: backend.nextId(),
            text: 'ya',
            replyToMessageId: job.result!.assistantMessageId,
            attachmentIds: [up.uploadId],
          ),
        );
        Job after;
        do {
          after = await backend.repo.getJob(answer.jobId);
        } while (!after.status.stopsPolling);
        expect(backend.repo.confirmedActionCount, 0);
      },
    );
  });
}

class _HangingAdapter implements HttpClientAdapter {
  _HangingAdapter(this.gate);

  final Completer<void> gate;
  final started = Completer<void>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    started.complete();
    await cancelFuture;
    throw DioException(requestOptions: options, type: DioExceptionType.cancel);
  }

  @override
  void close({bool force = false}) {}
}

class _ThrowingAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => throw DioException(
    requestOptions: options,
    type: DioExceptionType.connectionError,
  );

  @override
  void close({bool force = false}) {}
}
