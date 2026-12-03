import '../api/api_failure.dart';
import 'hyera_repository.dart';
import 'models.dart';

/// Skenario simulasi untuk mock (dipilih di Settings, in-memory).
enum MockScenario {
  normal('Normal'),
  networkError('Jaringan gagal'),
  ackLost('Respons kirim hilang (timeout)'),
  jobFails('Job gagal'),
  malformedResponse('Respons rusak');

  const MockScenario(this.label);

  final String label;
}

/// Mock backend in-memory dengan fixture 100% sintetis. Tidak ada request
/// jaringan. Respons dibangun sebagai JSON lalu di-parse dengan model yang
/// sama seperti jalur HTTP, sehingga kontrak ikut teruji.
///
/// Simulasi server: idempotency per `client_message_id` (replay key sama →
/// job sama; payload beda → 409), dan job berjalan
/// `queued → running → succeeded/failed` seiring polling.
class MockHyeraRepository implements HyeraRepository {
  MockHyeraRepository({
    MockScenario Function()? scenario,
    this.latency = const Duration(milliseconds: 400),
  }) : _scenario = scenario ?? (() => MockScenario.normal);

  static const contractVersion = 'v1';

  final MockScenario Function() _scenario;
  final Duration latency;

  final Map<String, _Submission> _submissions = {};
  final Map<String, _MockJob> _jobs = {};

  /// Jumlah pesan unik yang "tersimpan di server" mock.
  int get storedMessageCount => _submissions.length;

  @override
  Future<HealthStatus> health() => _respond(
    () => {'api_contract_version': contractVersion, 'status': 'ok'},
    HealthStatus.fromJson,
  );

  @override
  Future<Me> me() => _respond(
    () => {
      'api_contract_version': contractVersion,
      'user': {'display_name': 'Owner Demo'},
      'capabilities': {
        'text_chat': true,
        'attachments': false,
        'push_notifications': false,
      },
    },
    Me.fromJson,
  );

  @override
  Future<JobAccepted> submitMessage(SubmitMessageRequest request) async {
    final scenario = _scenario();
    await _delay();
    if (scenario == MockScenario.networkError) {
      throw ApiFailure.fromCode(ApiErrorCode.networkUnavailable);
    }
    final key = request.clientMessageId;
    final fingerprint = _fingerprint(request);
    final existing = _submissions[key];
    if (existing != null) {
      if (existing.fingerprint != fingerprint) {
        throw ApiFailure.fromHttpError(409, {
          'code': 'idempotency_conflict',
          'safe_message':
              'ID pesan sudah dipakai untuk isi yang berbeda. Pesan tidak '
              'dikirim ulang.',
          'correlation_id': 'corr-demo-409',
          'retryable': false,
        });
      }
      return _parse(existing.accepted, JobAccepted.fromJson);
    }
    final n = _submissions.length + 1;
    final jobId = 'job-demo-${_pad(n)}';
    final accepted = {
      'api_contract_version': contractVersion,
      'request_id': 'req-demo-${_pad(n)}',
      'message_id': 'msg-server-${_pad(n)}',
      'job_id': jobId,
      'status': 'queued',
      'status_url': '/api/v1/jobs/$jobId',
    };
    _submissions[key] = _Submission(fingerprint, accepted);
    _jobs[jobId] = _MockJob(
      willFail: scenario == MockScenario.jobFails,
      malformed: scenario == MockScenario.malformedResponse,
    );
    if (scenario == MockScenario.ackLost) {
      // Server sudah menyimpan, tetapi client tidak menerima respons.
      throw ApiFailure.fromCode(ApiErrorCode.timeout);
    }
    return _parse(accepted, JobAccepted.fromJson);
  }

  @override
  Future<Job> getJob(String jobId) async {
    final scenario = _scenario();
    await _delay();
    if (scenario == MockScenario.networkError) {
      throw ApiFailure.fromCode(ApiErrorCode.networkUnavailable);
    }
    final job = _jobs[jobId];
    if (job == null) throw ApiFailure.fromHttpError(404, null);
    job.polls++;
    if (job.malformed) {
      // Respons rusak: field `status` hilang, `job_id` bertipe salah.
      return _parse({
        'api_contract_version': contractVersion,
        'job_id': 42,
      }, Job.fromJson);
    }
    final Map<String, Object?> body = {
      'api_contract_version': contractVersion,
      'job_id': jobId,
      'retry_after_ms': 500,
    };
    if (job.polls == 1) {
      body['status'] = 'queued';
    } else if (job.polls == 2) {
      body['status'] = 'running';
    } else if (job.willFail) {
      body['status'] = 'failed';
      body['error'] = {
        'code': 'upstream_failed',
        'safe_message': 'HYERA gagal memproses pesan demo ini.',
        'correlation_id': 'corr-demo-job',
        'retryable': false,
      };
    } else {
      body['status'] = 'succeeded';
      body['result'] = {
        'assistant_message_id': 'msg-assistant-${jobId.split('-').last}',
        'text':
            'Ini balasan demo dari mock (data sintetis). HYERA App belum '
            'terhubung ke backend.',
        'source_status': 'ok',
      };
    }
    return _parse(body, Job.fromJson);
  }

  Future<T> _respond<T>(
    Map<String, Object?> Function() body,
    T Function(Map<String, Object?>) parse,
  ) async {
    final scenario = _scenario();
    await _delay();
    if (scenario == MockScenario.networkError) {
      throw ApiFailure.fromCode(ApiErrorCode.networkUnavailable);
    }
    if (scenario == MockScenario.malformedResponse) {
      return _parse({'api_contract_version': 'v99'}, parse);
    }
    return _parse(body(), parse);
  }

  T _parse<T>(Map<String, Object?> body, T Function(Map<String, Object?>) f) =>
      f(body);

  Future<void> _delay() => Future<void>.delayed(latency);

  static String _fingerprint(SubmitMessageRequest r) =>
      [r.conversationId, r.text, r.replyToMessageId ?? ''].join('\u0000');

  static String _pad(int n) => n.toString().padLeft(3, '0');
}

class _Submission {
  _Submission(this.fingerprint, this.accepted);

  final String fingerprint;
  final Map<String, Object?> accepted;
}

class _MockJob {
  _MockJob({required this.willFail, required this.malformed});

  final bool willFail;
  final bool malformed;
  int polls = 0;
}
