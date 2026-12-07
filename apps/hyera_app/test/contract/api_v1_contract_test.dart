import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/api/dio_client.dart';
import 'package:hyera_app/core/api/token_store.dart';
import 'package:hyera_app/core/backend/http_hyera_repository.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/core/config/app_config.dart';

import '../helpers/fake_server_adapter.dart';

const _jobPath = 'GET /api/v1/jobs/job-demo-001';

({HttpHyeraRepository repo, FakeServerAdapter server}) _setup(
  Map<String, Object Function(RequestOptions)> routes,
) {
  final server = FakeServerAdapter(routes);
  final tokens = InMemoryTokenStore()..writeAccessToken('hyr_tokenUjiSintetis');
  final dio = buildHyeraDio(
    const AppConfig(apiBaseUrl: 'https://gw.example.test'),
    tokenStore: tokens,
    adapter: server,
  );
  return (repo: HttpHyeraRepository(dio), server: server);
}

Object Function(RequestOptions) _ok(String name, [int status = 200]) =>
    (_) => FakeReply(status, fixture(name));

TypeMatcher<ApiFailure> _failure(String code) =>
    isA<ApiFailure>().having((f) => f.code, 'code', code);

void main() {
  group('respons valid', () {
    test('health: status dan versi kontrak terdeteksi', () async {
      final s = _setup({'GET /api/v1/health': _ok('health_ok.json')});
      final h = await s.repo.health();
      expect(h.status, 'ok');
      expect(h.apiContractVersion, 'v1');
    });

    test('me: nama dan capabilities', () async {
      final s = _setup({'GET /api/v1/me': _ok('me_ok.json')});
      final me = await s.repo.me();
      expect(me.displayName, 'Owner Demo');
      expect(me.capabilities.textChat, isFalse);
      expect(me.capabilities.attachments, isFalse);
      expect(me.device.deviceName, 'HP Demo');
      expect(me.device.expiresAt, DateTime.utc(2027, 3, 4, 3));
    });

    test('submit pesan: 202 → job queued, header dan body benar', () async {
      final s = _setup({
        'POST /api/v1/messages': _ok('message_accepted.json', 202),
      });
      final accepted = await s.repo.submitMessage(
        const SubmitMessageRequest(
          clientMessageId: 'msg-demo-001',
          text: 'Tampilkan task hari ini',
        ),
      );
      expect(accepted.jobId, 'job-demo-001');
      expect(accepted.status, JobStatus.queued);
      expect(accepted.statusUrl, '/api/v1/jobs/job-demo-001');

      final req = s.server.requests.single;
      expect(req.headers['Idempotency-Key'], 'msg-demo-001');
      expect(req.headers['X-Correlation-ID'], startsWith('corr-'));
      expect(req.headers['Authorization'], 'Bearer hyr_tokenUjiSintetis');
      expect(req.data, {
        'client_message_id': 'msg-demo-001',
        'conversation_id': 'personal-default',
        'type': 'text',
        'text': 'Tampilkan task hari ini',
        'reply_to_message_id': null,
      });
      final body = req.data as Map<String, Object?>;
      for (final forbidden in ['user_id', 'chat_id', 'effective_session_key']) {
        expect(body.containsKey(forbidden), isFalse);
      }
    });

    test('correlation ID unik per request', () async {
      final s = _setup({'GET /api/v1/health': _ok('health_ok.json')});
      await s.repo.health();
      await s.repo.health();
      final ids = s.server.requests
          .map((r) => r.headers['X-Correlation-ID'])
          .toSet();
      expect(ids, hasLength(2));
    });

    test('job running membawa retry_after_ms', () async {
      final s = _setup({_jobPath: _ok('job_running.json')});
      final job = await s.repo.getJob('job-demo-001');
      expect(job.status, JobStatus.running);
      expect(job.status.stopsPolling, isFalse);
      expect(job.retryAfterMs, 1000);
    });

    test('job succeeded membawa result dan source_status', () async {
      final s = _setup({_jobPath: _ok('job_succeeded.json')});
      final job = await s.repo.getJob('job-demo-001');
      expect(job.status, JobStatus.succeeded);
      expect(job.result?.text, 'Balasan demo sintetis.');
      expect(job.result?.sourceStatus, 'ok');
    });

    test('job failed membawa error aman', () async {
      final s = _setup({_jobPath: _ok('job_failed.json')});
      final job = await s.repo.getJob('job-demo-001');
      expect(job.status, JobStatus.failed);
      expect(job.error?.safeMessage, 'HYERA gagal memproses pesan.');
      expect(job.error?.retryable, isFalse);
    });

    test('status job tak dikenal → unknown, tidak crash', () async {
      final s = _setup({_jobPath: _ok('job_unknown_status.json')});
      final job = await s.repo.getJob('job-demo-001');
      expect(job.status, JobStatus.unknown);
      expect(job.status.stopsPolling, isTrue);
    });
  });

  group('respons tidak valid → ApiFailure aman', () {
    final cases = <String, (String, String)>{
      'field hilang (status)': ('job_missing_status.json', _jobPath),
      'tipe salah (job_id angka)': ('job_wrong_type.json', _jobPath),
      'versi kontrak hilang': (
        'health_missing_version.json',
        'GET /api/v1/health',
      ),
      'body JSON rusak': ('malformed.json', 'GET /api/v1/health'),
      'body bukan object': ('array_body.json', 'GET /api/v1/health'),
    };
    cases.forEach((name, c) {
      test(name, () async {
        final s = _setup({c.$2: _ok(c.$1)});
        final Future<Object> call = c.$2 == _jobPath
            ? s.repo.getJob('job-demo-001')
            : s.repo.health();
        await expectLater(call, throwsA(_failure('invalid_response')));
      });
    });

    test('versi kontrak tidak dikenal', () async {
      final s = _setup({
        'GET /api/v1/health': _ok('health_unknown_version.json'),
      });
      await expectLater(
        s.repo.health(),
        throwsA(_failure('unsupported_contract_version')),
      );
    });

    test('body kosong', () async {
      final s = _setup({'GET /api/v1/health': (_) => const FakeReply(200, '')});
      await expectLater(s.repo.health(), throwsA(_failure('invalid_response')));
    });

    test('failure membawa correlation ID request', () async {
      final s = _setup({'GET /api/v1/health': _ok('malformed.json')});
      try {
        await s.repo.health();
        fail('harus gagal');
      } on ApiFailure catch (f) {
        expect(f.correlationId, startsWith('corr-'));
      }
    });
  });

  group('error HTTP dan transport teredaksi', () {
    test('409 memakai body error aman dari server', () async {
      final s = _setup({'POST /api/v1/messages': _ok('error_409.json', 409)});
      try {
        await s.repo.submitMessage(
          const SubmitMessageRequest(
            clientMessageId: 'msg-demo-001',
            text: 'x',
          ),
        );
        fail('harus gagal');
      } on ApiFailure catch (f) {
        expect(f.code, 'idempotency_conflict');
        expect(f.httpStatus, 409);
        expect(f.safeMessage, 'ID pesan sudah dipakai untuk isi yang berbeda.');
        expect(f.correlationId, 'corr-demo-409');
        expect(f.retryable, isFalse);
      }
    });

    test('500 dengan HTML/stacktrace tidak bocor', () async {
      final s = _setup({'GET /api/v1/health': _ok('error_500.html', 500)});
      try {
        await s.repo.health();
        fail('harus gagal');
      } on ApiFailure catch (f) {
        expect(f.code, 'server_error');
        expect(f.retryable, isTrue);
        for (final leaked in ['Traceback', 'Postgres', 'SELECT', '<html']) {
          expect(f.safeMessage, isNot(contains(leaked)));
          expect(f.toString(), isNot(contains(leaked)));
        }
      }
    });

    final statusCases = {
      401: 'unauthorized',
      403: 'forbidden',
      404: 'not_found',
      413: 'payload_too_large',
      422: 'invalid_request',
      429: 'rate_limited',
      503: 'server_error',
    };
    statusCases.forEach((status, code) {
      test('HTTP $status → $code', () async {
        final s = _setup({'GET /api/v1/health': (_) => FakeReply(status, '')});
        await expectLater(s.repo.health(), throwsA(_failure(code)));
      });
    });

    test('timeout → timeout, retryable', () async {
      final s = _setup({
        'GET /api/v1/health': (_) => DioExceptionType.connectionTimeout,
      });
      await expectLater(
        s.repo.health(),
        throwsA(_failure('timeout').having((f) => f.retryable, 'r', isTrue)),
      );
    });

    test('tanpa koneksi → network_unavailable', () async {
      final s = _setup({
        'GET /api/v1/health': (_) => DioExceptionType.connectionError,
      });
      await expectLater(
        s.repo.health(),
        throwsA(_failure('network_unavailable')),
      );
    });

    test('sertifikat buruk → tls_error, tidak di-bypass', () async {
      final s = _setup({
        'GET /api/v1/health': (_) => DioExceptionType.badCertificate,
      });
      await expectLater(s.repo.health(), throwsA(_failure('tls_error')));
    });

    test('submit tanpa Idempotency-Key ditolak sebelum dikirim', () async {
      final s = _setup({
        'POST /api/v1/messages': _ok('message_accepted.json', 202),
      });
      final dio = buildHyeraDio(
        const AppConfig(apiBaseUrl: 'https://gw.example.test'),
        tokenStore: InMemoryTokenStore(),
        adapter: s.server,
      );
      await expectLater(
        dio.post<String>('/api/v1/messages', data: {'text': 'x'}),
        throwsA(
          isA<DioException>().having(
            (e) => (e.error as ApiFailure?)?.code,
            'code',
            'client_error',
          ),
        ),
      );
      expect(s.server.requests, isEmpty);
    });
  });
}
