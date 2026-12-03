import 'dart:math';

import '../api/api_failure.dart';
import '../api/token_store.dart';
import '../session/pairing_code.dart';
import 'hyera_repository.dart';
import 'models.dart';

/// Skenario simulasi untuk mock (dipilih di Settings, in-memory).
enum MockScenario {
  normal('Normal'),
  networkError('Jaringan gagal'),
  ackLost('Respons kirim hilang (timeout)'),
  jobFails('Job gagal'),
  malformedResponse('Respons rusak'),
  rateLimited('Rate limit (429)');

  const MockScenario(this.label);

  final String label;
}

/// Mock gateway in-memory dengan data 100% sintetis. Tidak ada request
/// jaringan. Respons dibangun sebagai JSON lalu di-parse dengan model yang
/// sama seperti jalur HTTP, sehingga kontrak ikut teruji.
///
/// Meniru gateway-v0.1-design.md §5–§6: kode pairing sekali pakai 10 menit,
/// hangus setelah 5 percobaan salah, maks 2 perangkat aktif, token bisa
/// dicabut, rate limit enroll. Juga meniru alur pesan/job (mock saja).
class MockHyeraRepository implements HyeraRepository {
  MockHyeraRepository({
    required TokenStore tokenStore,
    MockScenario Function()? scenario,
    this.latency = const Duration(milliseconds: 400),
    DateTime Function()? now,
    Random? random,
    this.textChat = true,
  }) : _tokenStore = tokenStore,
       _scenario = scenario ?? (() => MockScenario.normal),
       _now = now ?? DateTime.now,
       _random = random ?? Random.secure();

  static const contractVersion = 'v1';
  static const maxDevices = 2;
  static const maxWrongAttempts = 5;
  static const codeTtl = Duration(minutes: 10);
  static const tokenTtl = Duration(days: 90);
  static const enrollLimit = 10;
  static const enrollWindow = Duration(minutes: 15);

  final TokenStore _tokenStore;
  final MockScenario Function() _scenario;
  final DateTime Function() _now;
  final Random _random;
  final Duration latency;

  /// Nilai `capabilities.text_chat` di `me`. Mock menyalakan chat demo;
  /// gateway-v0.1.0 sungguhan mengirim `false`.
  final bool textChat;

  final Map<String, _MockCode> _codes = {};
  final Map<String, _MockDevice> _devicesByToken = {};
  final List<DateTime> _enrollCalls = [];
  final Map<String, _Submission> _submissions = {};
  final Map<String, _MockJob> _jobs = {};

  /// Jumlah pesan unik yang "tersimpan di server" mock.
  int get storedMessageCount => _submissions.length;

  int get activeDeviceCount =>
      _devicesByToken.values.where((d) => !d.revoked).length;

  // ---- Meniru CLI server (`python -m gateway pair` / `revoke`) ----

  /// Membuat kode pairing baru; mengembalikan bentuk tampil `XXXX-XXXX`.
  String issuePairingCode([String? code]) {
    final c = code == null
        ? List.generate(
            PairingCode.length,
            (_) => PairingCode.alphabet[_random.nextInt(32)],
          ).join()
        : PairingCode.normalize(code)!;
    _codes[c] = _MockCode(_now().add(codeTtl));
    return PairingCode.display(c);
  }

  /// Mencabut perangkat dari "server".
  void revokeDevice(String deviceId) {
    for (final d in _devicesByToken.values) {
      if (d.deviceId == deviceId) d.revoked = true;
    }
  }

  // ---- Endpoint ----

  @override
  Future<HealthStatus> health() => _respond(
    () => {'api_contract_version': contractVersion, 'status': 'ok'},
    HealthStatus.fromJson,
  );

  @override
  Future<EnrollResult> enroll(EnrollRequest request) async {
    await _precheck();
    final now = _now();
    _enrollCalls
      ..removeWhere((t) => now.difference(t) >= enrollWindow)
      ..add(now);
    if (_enrollCalls.length > enrollLimit) {
      throw _rateLimited(enrollWindow.inSeconds);
    }
    final code = _codes[request.pairingCode];
    final valid =
        code != null &&
        !code.used &&
        code.wrongAttempts < maxWrongAttempts &&
        now.isBefore(code.expiresAt);
    if (!valid) {
      // Percobaan salah dihitung pada kode aktif; 5 salah → hangus.
      for (final c in _codes.values.where((c) => !c.used)) {
        c.wrongAttempts++;
      }
      throw _error(401, 'pairing_invalid', 'Kode pairing tidak valid.');
    }
    if (activeDeviceCount >= maxDevices) {
      throw _error(409, 'device_limit', 'Sudah ada 2 perangkat terdaftar.');
    }
    code.used = true;
    final token = 'hyr_mock_${_hex(16)}';
    final device = _MockDevice(
      deviceId: '${_hex(4)}-${_hex(2)}-${_hex(2)}-${_hex(2)}-${_hex(6)}',
      name: request.deviceName,
      enrolledAt: now,
      expiresAt: now.add(tokenTtl),
    );
    _devicesByToken[token] = device;
    return EnrollResult.fromJson({
      'api_contract_version': contractVersion,
      'access_token': token,
      'token_type': 'Bearer',
      'device_id': device.deviceId,
      'expires_at': device.expiresAt.toUtc().toIso8601String(),
    });
  }

  @override
  Future<Me> me() async {
    final scenario = _scenario();
    await _precheck();
    final device = await _requireDevice();
    if (scenario == MockScenario.malformedResponse) {
      return Me.fromJson({'api_contract_version': 'v99'});
    }
    return Me.fromJson({
      'api_contract_version': contractVersion,
      'user': {'display_name': 'Owner Demo'},
      'device': {
        'device_id': device.deviceId,
        'device_name': device.name,
        'enrolled_at': device.enrolledAt.toUtc().toIso8601String(),
        'expires_at': device.expiresAt.toUtc().toIso8601String(),
      },
      'capabilities': {
        'text_chat': textChat,
        'attachments': false,
        'push_notifications': false,
      },
    });
  }

  @override
  Future<LogoutResult> logout() async {
    await _precheck();
    final device = await _requireDevice();
    device.revoked = true;
    return LogoutResult.fromJson({
      'api_contract_version': contractVersion,
      'status': 'logged_out',
    });
  }

  @override
  Future<JobAccepted> submitMessage(SubmitMessageRequest request) async {
    final scenario = _scenario();
    await _precheck();
    await _requireDevice();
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
      return JobAccepted.fromJson(existing.accepted);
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
    return JobAccepted.fromJson(accepted);
  }

  @override
  Future<Job> getJob(String jobId) async {
    await _precheck();
    await _requireDevice();
    final job = _jobs[jobId];
    if (job == null) throw ApiFailure.fromHttpError(404, null);
    job.polls++;
    if (job.malformed) {
      // Respons rusak: field `status` hilang, `job_id` bertipe salah.
      return Job.fromJson({
        'api_contract_version': contractVersion,
        'job_id': 42,
      });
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
    return Job.fromJson(body);
  }

  // ---- Helper ----

  Future<T> _respond<T>(
    Map<String, Object?> Function() body,
    T Function(Map<String, Object?>) parse,
  ) async {
    final scenario = _scenario();
    await _precheck();
    if (scenario == MockScenario.malformedResponse) {
      return parse({'api_contract_version': 'v99'});
    }
    return parse(body());
  }

  /// Latensi + skenario yang berlaku untuk semua endpoint.
  Future<void> _precheck() async {
    final scenario = _scenario();
    await Future<void>.delayed(latency);
    if (scenario == MockScenario.networkError) {
      throw ApiFailure.fromCode(ApiErrorCode.networkUnavailable);
    }
    if (scenario == MockScenario.rateLimited) throw _rateLimited(30);
  }

  Future<_MockDevice> _requireDevice() async {
    final token = await _tokenStore.readAccessToken();
    final device = token == null ? null : _devicesByToken[token];
    if (device == null ||
        device.revoked ||
        !_now().isBefore(device.expiresAt)) {
      throw _error(401, 'unauthorized', 'Sesi tidak valid.');
    }
    return device;
  }

  static ApiFailure _error(int status, String code, String message) =>
      ApiFailure.fromHttpError(status, {
        'code': code,
        'safe_message': message,
        'correlation_id': 'corr-demo-$status',
        'retryable': false,
      });

  static ApiFailure _rateLimited(int seconds) => ApiFailure.fromHttpError(429, {
    'code': 'rate_limited',
    'safe_message': 'Terlalu banyak percobaan. Tunggu sebentar.',
    'correlation_id': 'corr-demo-429',
    'retryable': true,
  }, retryAfterHeader: '$seconds');

  String _hex(int bytes) => List.generate(
    bytes,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  static String _fingerprint(SubmitMessageRequest r) =>
      [r.conversationId, r.text, r.replyToMessageId ?? ''].join('\u0000');

  static String _pad(int n) => n.toString().padLeft(3, '0');
}

class _MockCode {
  _MockCode(this.expiresAt);

  final DateTime expiresAt;
  bool used = false;
  int wrongAttempts = 0;
}

class _MockDevice {
  _MockDevice({
    required this.deviceId,
    required this.name,
    required this.enrolledAt,
    required this.expiresAt,
  });

  final String deviceId;
  final String name;
  final DateTime enrolledAt;
  final DateTime expiresAt;
  bool revoked = false;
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
