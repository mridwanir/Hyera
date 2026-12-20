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
  rateLimited('Rate limit (429)'),
  slowJob('Job lambat (tidak selesai)'),
  needsConfirmation('Aksi tulis → kartu konfirmasi'),
  confirmationExpired('Konfirmasi sudah kedaluwarsa'),
  jobTimeout('Job timeout (hasil tidak pasti)'),
  chatUnavailable('Chat dimatikan (503)'),
  longHistory('Riwayat panjang (berhalaman)');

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
    this.attachments = false,
    this.voiceNotes = false,
    this.financeRead = false,
    this.limits = UploadLimits.fallback,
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

  /// Nilai `capabilities.attachments`. Bawaan `false` seperti produksi
  /// sebelum gateway-v0.3.0; test dan mode contoh menyalakannya.
  final bool attachments;

  /// Nilai `capabilities.voice_notes` (mic di kotak tulis). Bawaan `false`.
  final bool voiceNotes;

  /// Nilai `capabilities.finance_read`. Bawaan `false` (Finance mati).
  final bool financeRead;
  final UploadLimits limits;

  final Map<String, _MockCode> _codes = {};
  final Map<String, _MockDevice> _devicesByToken = {};
  final List<DateTime> _enrollCalls = [];
  final Map<String, _Submission> _submissions = {};
  final Map<String, _MockJob> _jobs = {};
  final List<_MockMessage> _messages = [];
  final Map<String, _MockUpload> _uploads = {};
  final Map<String, String> _uploadIdsByKey = {};
  bool _historySeeded = false;

  /// Jumlah aksi tulis yang dikonfirmasi "ya" (mock). Untuk test.
  int confirmedActionCount = 0;

  static const maxTextLength = 4000;
  static const maxActiveJobs = 2;
  static const confirmationTtl = Duration(minutes: 5);
  static const seededHistoryCount = 60;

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
        'attachments': attachments,
        'voice_notes': voiceNotes,
        'push_notifications': false,
        'finance_read': financeRead,
      },
      'limits': {
        'max_upload_bytes': limits.maxUploadBytes,
        'max_images_per_message': limits.maxImagesPerMessage,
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
    _requireChat(scenario);
    final key = request.clientMessageId;
    if (request.attachmentIds.isNotEmpty && !attachments) {
      throw _error(
        503,
        'uploads_unavailable',
        'Pengiriman berkas belum tersedia.',
      );
    }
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
      // Replay: sama persis kecuali status saat ini.
      final job = _jobs[existing.accepted['job_id']]!;
      return JobAccepted.fromJson({
        ...existing.accepted,
        'status': _jobStatus(job),
      });
    }
    final text = request.text.trim();
    if (text.length > maxTextLength) {
      throw _error(413, 'payload_too_large', 'Pesan terlalu panjang.');
    }
    if ((text.isEmpty && request.attachmentIds.isEmpty) ||
        RegExp(r'[\x00-\x08\x0B-\x1F\x7F]').hasMatch(text)) {
      throw _error(422, 'invalid_request', 'Permintaan tidak valid.');
    }
    final ready = _claimUploads(request.attachmentIds);
    final replyTo = request.replyToMessageId;
    if (replyTo != null &&
        !_messages.any(
          (m) => m.id == replyTo && m.role == MessageRole.assistant,
        )) {
      throw _error(404, 'not_found', 'Data tidak ditemukan.');
    }
    final active = _jobs.values.where((j) => !j.isFinal).length;
    if (active >= maxActiveJobs) throw _rateLimited(5);
    for (final u in ready) {
      u.attached = true;
    }

    final n = _submissions.length + 1;
    final jobId = 'job-demo-${_pad(n)}';
    final userMessageId = 'msg-server-${_pad(n)}';
    final accepted = {
      'api_contract_version': contractVersion,
      'request_id': 'req-demo-${_pad(n)}',
      'message_id': userMessageId,
      'job_id': jobId,
      'status': 'queued',
      'status_url': '/api/v1/jobs/$jobId',
    };
    _submissions[key] = _Submission(fingerprint, accepted);
    _jobs[jobId] = _MockJob(
      id: jobId,
      text: text,
      replyTo: replyTo,
      attachments: [for (final u in ready) u.metadata],
      kind: switch (scenario) {
        MockScenario.jobFails => _JobKind.fail,
        MockScenario.malformedResponse => _JobKind.malformed,
        MockScenario.slowJob => _JobKind.slow,
        MockScenario.needsConfirmation => _JobKind.confirm,
        MockScenario.confirmationExpired => _JobKind.confirmExpired,
        MockScenario.jobTimeout => _JobKind.timeout,
        _ => _JobKind.ok,
      },
    );
    _messages.add(
      _MockMessage(
        id: userMessageId,
        role: MessageRole.user,
        text: text,
        createdAt: _now(),
        jobId: jobId,
        replyTo: replyTo,
        attachments: [for (final u in ready) u.metadata],
      ),
    );
    if (scenario == MockScenario.ackLost) {
      // Server sudah menyimpan, tetapi client tidak menerima respons.
      throw ApiFailure.fromCode(ApiErrorCode.timeout);
    }
    return JobAccepted.fromJson(accepted);
  }

  @override
  Future<Job> getJob(String jobId) async {
    final scenario = _scenario();
    await _precheck();
    await _requireDevice();
    _requireChat(scenario);
    final job = _jobs[jobId];
    if (job == null) throw ApiFailure.fromHttpError(404, null);
    if (job.kind == _JobKind.malformed) {
      // Respons rusak: field `status` hilang, `job_id` bertipe salah.
      return Job.fromJson({
        'api_contract_version': contractVersion,
        'job_id': 42,
      });
    }
    _advance(job);
    return Job.fromJson(_jobBody(job));
  }

  @override
  Future<CancelResult> cancelJob(String jobId) async {
    final scenario = _scenario();
    await _precheck();
    await _requireDevice();
    _requireChat(scenario);
    final job = _jobs[jobId];
    if (job == null) throw ApiFailure.fromHttpError(404, null);
    if (job.status == 'queued') {
      job.status = 'cancelled';
    } else if (job.status == 'running') {
      job.status = 'cancel_requested';
    }
    return CancelResult.fromJson({
      'api_contract_version': contractVersion,
      'job_id': jobId,
      'status': job.status,
    });
  }

  @override
  Future<MessagePage> listMessages({int limit = 30, String? before}) async {
    final scenario = _scenario();
    await _precheck();
    await _requireDevice();
    _requireChat(scenario);
    if (scenario == MockScenario.longHistory && !_historySeeded) {
      _historySeeded = true;
      final base = _now().subtract(const Duration(days: 1));
      _messages.insertAll(0, [
        for (var i = 0; i < seededHistoryCount; i++)
          _MockMessage(
            id: 'msg-seed-${_pad(i)}',
            role: i.isEven ? MessageRole.user : MessageRole.assistant,
            text: i.isEven
                ? 'Pertanyaan sintetis ke-${i ~/ 2 + 1}'
                : 'Jawaban sintetis ke-${i ~/ 2 + 1}',
            createdAt: base.add(Duration(minutes: i)),
          ),
      ]);
    }
    final size = limit.clamp(1, 50);
    final newestFirst = _messages.reversed.toList();
    var offset = 0;
    if (before != null) {
      final parsed = before.startsWith('c')
          ? int.tryParse(before.substring(1))
          : null;
      if (parsed == null || parsed < 0 || parsed > newestFirst.length) {
        throw _error(422, 'invalid_request', 'Permintaan tidak valid.');
      }
      offset = parsed;
    }
    final end = (offset + size).clamp(0, newestFirst.length);
    final slice = newestFirst.sublist(offset, end);
    return MessagePage.fromJson({
      'api_contract_version': contractVersion,
      'items': [for (final m in slice) _messageBody(m)],
      'next_cursor': end < newestFirst.length ? 'c$end' : null,
    });
  }

  // ---- Mesin job ----

  /// Memajukan job satu langkah per poll: queued → running → final.
  void _advance(_MockJob job) {
    if (job.isFinal) return;
    if (job.status == 'cancel_requested') {
      // n8n tidak bisa dihentikan di tengah: hasil diabaikan untuk job,
      // balasan tetap tercatat di riwayat (§4.3).
      job.status = 'cancelled';
      job.outcomeUnknown = true;
      _addAssistant(job, 'Balasan terlambat (sintetis).');
      return;
    }
    job.polls++;
    if (job.polls == 1) return;
    if (job.polls == 2) {
      job.status = 'running';
      return;
    }
    switch (job.kind) {
      case _JobKind.slow:
        return; // tidak pernah selesai
      case _JobKind.fail:
        job.status = 'failed';
        job.errorCode = 'core_error';
      case _JobKind.timeout:
        job.status = 'failed';
        job.errorCode = 'job_timeout';
        job.outcomeUnknown = true;
      case _JobKind.confirm || _JobKind.confirmExpired:
        if (_isAnswer(job)) {
          _answerConfirmation(job);
        } else {
          job.status = 'awaiting_confirmation';
          final expires = job.kind == _JobKind.confirmExpired
              ? _now().subtract(const Duration(minutes: 1))
              : _now().add(confirmationTtl);
          job.confirmationExpiresAt = expires;
          job.assistantId = _addAssistant(
            job,
            'Catat pengeluaran Contoh Rp10.000? Balas ya atau batal.',
            confirmation: {
              'summary': 'Pengeluaran Contoh Rp10.000',
              'expires_at': expires.toUtc().toIso8601String(),
              'action_type': 'cashflow_write',
            },
          ).id;
        }
      case _JobKind.ok || _JobKind.malformed:
        if (_isAnswer(job)) {
          _answerConfirmation(job);
        } else {
          job.status = 'succeeded';
          job.assistantId = _addAssistant(
            job,
            'Ini balasan demo dari mock (data sintetis). HYERA App belum '
            'terhubung ke backend.',
          ).id;
        }
    }
  }

  bool _isAnswer(_MockJob job) {
    // Konfirmasi tidak pernah dijawab lewat lampiran.
    if (job.attachments.isNotEmpty) return false;
    final t = job.text.toLowerCase();
    final preview = _messages
        .where((m) => m.id == job.replyTo && m.confirmation != null)
        .firstOrNull;
    return preview != null && (t == 'ya' || t == 'batal');
  }

  /// Jawaban "ya"/"batal" adalah pesan biasa → job baru. Keputusan akhir
  /// ada di "Core" mock (termasuk kedaluwarsa), bukan di App.
  void _answerConfirmation(_MockJob job) {
    final preview = _messages.firstWhere((m) => m.id == job.replyTo);
    final expires = DateTime.parse(
      preview.confirmation!['expires_at']! as String,
    );
    final String reply;
    if (!_now().isBefore(expires)) {
      reply = 'Konfirmasi sudah kedaluwarsa. Tidak ada yang dicatat.';
    } else if (job.text.toLowerCase() == 'ya') {
      confirmedActionCount++;
      reply = 'Sudah dicatat (sintetis).';
    } else {
      reply = 'Dibatalkan. Tidak ada yang dicatat.';
    }
    job.status = 'succeeded';
    job.assistantId = _addAssistant(job, reply).id;
  }

  _MockMessage _addAssistant(
    _MockJob job,
    String text, {
    Map<String, Object?>? confirmation,
  }) {
    final m = _MockMessage(
      id: 'msg-assistant-${job.id.split('-').last}',
      role: MessageRole.assistant,
      text: text,
      createdAt: _now(),
      jobId: job.id,
      confirmation: confirmation,
    );
    _messages.add(m);
    return m;
  }

  String _jobStatus(_MockJob job) => job.status;

  Map<String, Object?> _jobBody(_MockJob job) {
    final body = <String, Object?>{
      'api_contract_version': contractVersion,
      'job_id': job.id,
      'status': job.status,
      'outcome_unknown': job.outcomeUnknown,
    };
    if (!job.isFinal) body['retry_after_ms'] = 500;
    if (job.attachments.isNotEmpty) {
      body['attachments'] = [for (final a in job.attachments) a];
    }
    switch (job.status) {
      case 'succeeded' || 'awaiting_confirmation':
        final m = _messages.firstWhere((m) => m.id == job.assistantId);
        body['result'] = {
          'assistant_message_id': m.id,
          'text': m.text,
          'source_status': job.status == 'succeeded' ? 'ok' : null,
        };
        if (m.confirmation != null) {
          body['confirmation'] = {
            'confirmation_id': 'conf-${job.id}',
            ...m.confirmation!,
          };
        }
      case 'failed':
        final timeout = job.errorCode == 'job_timeout';
        body['error'] = {
          'code': job.errorCode,
          'safe_message': timeout
              ? 'Waktu pemrosesan habis.'
              : 'HYERA gagal memproses pesan demo ini.',
          'correlation_id': 'corr-demo-job',
          'retryable': !timeout,
        };
      case 'cancelled':
        body['error'] = {
          'code': 'cancelled',
          'safe_message': 'Pesan dibatalkan.',
          'correlation_id': 'corr-demo-cancel',
          'retryable': false,
        };
    }
    return body;
  }

  Map<String, Object?> _messageBody(_MockMessage m) => {
    'message_id': m.id,
    'role': m.role.wire,
    // R5: label pengganti bila pesan berlampiran tanpa teks.
    'text': m.text.isEmpty && m.attachments.isNotEmpty
        ? _attachmentLabel(m.attachments)
        : m.text,
    if (m.attachments.isNotEmpty) 'attachments': m.attachments,
    'created_at': m.createdAt.toUtc().toIso8601String(),
    'job_id': m.jobId,
    'reply_to_message_id': m.replyTo,
    'confirmation': m.confirmation,
  };

  static String _attachmentLabel(List<Map<String, Object?>> a) {
    final kind = a.first['kind'];
    if (kind == 'image') return 'Lampiran (${a.length} gambar)';
    if (kind == 'audio') return 'Pesan suara';
    return 'Lampiran: ${kind == 'pdf' ? 'PDF' : 'spreadsheet'}';
  }

  // ---- Titipan berkas (gateway-v0.3-design.md §4.1–§4.4c) ----

  static const _uploadKeyPattern = r'^[A-Za-z0-9_-]{8,64}$';
  static const uploadTtl = Duration(hours: 24);
  static const maxPendingUploads = 10;

  /// Jumlah titipan yang masih ada di "server" (belum dibuang). Untuk test.
  int get storedUploadCount => _uploads.length;

  /// Meniru penyapu server: titipan hilang, `POST /messages` → `410`.
  void expireUpload(String uploadId) => _uploads[uploadId]?.expired = true;

  @override
  Future<UploadedFile> uploadFile({
    required String idempotencyKey,
    required UploadSource source,
    void Function(int sent, int total)? onProgress,
    UploadCancelToken? cancel,
  }) async {
    final scenario = _scenario();
    await _precheck();
    await _requireDevice();
    if (!attachments) {
      throw _error(
        503,
        'uploads_unavailable',
        'Pengiriman berkas belum tersedia.',
      );
    }
    if (!RegExp(_uploadKeyPattern).hasMatch(idempotencyKey)) {
      throw _error(422, 'invalid_request', 'Permintaan tidak valid.');
    }
    if (source.size > limits.maxUploadBytes) {
      throw _error(
        413,
        'payload_too_large',
        'Berkas terlalu besar (maks 20 MB).',
      );
    }
    final kind = _kindForMime(source.mime);
    if (kind == null) {
      throw _error(
        415,
        'unsupported_media_type',
        'Jenis berkas tidak didukung atau isinya tidak sesuai.',
      );
    }
    // Byte "dikirim": aliran dibaca utuh dengan progres nyata per potongan.
    var sent = 0;
    await for (final chunk in source.open()) {
      if (cancel?.isCancelled ?? false) {
        throw ApiFailure.fromCode(ApiErrorCode.cancelled);
      }
      sent += chunk.length;
      onProgress?.call(sent, source.size);
      await Future<void>.delayed(Duration.zero);
    }
    if (cancel?.isCancelled ?? false) {
      throw ApiFailure.fromCode(ApiErrorCode.cancelled);
    }
    if (scenario == MockScenario.ackLost) {
      // Titipan tersimpan, tetapi jawaban hilang: Kirim ulang dengan key sama.
      _storeUpload(idempotencyKey, source, kind, sent);
      throw ApiFailure.fromCode(ApiErrorCode.timeout);
    }
    return _storeUpload(idempotencyKey, source, kind, sent);
  }

  UploadedFile _storeUpload(
    String key,
    UploadSource source,
    AttachmentKind kind,
    int size,
  ) {
    final existingId = _uploadIdsByKey[key];
    if (existingId != null) {
      final u = _uploads[existingId];
      if (u != null && (u.name != source.name || u.size != size)) {
        throw _error(
          409,
          'idempotency_conflict',
          'ID pesan sudah dipakai untuk isi yang berbeda.',
        );
      }
      // R15: titipan lama yang sudah hilang tetap dijawab dengan id lama.
      return UploadedFile.fromJson(
        _uploadBody(existingId, u, source, kind, size),
      );
    }
    if (_uploads.values.where((u) => !u.attached).length >= maxPendingUploads) {
      throw _rateLimited(60);
    }
    final id = 'upload-${_hex(6)}';
    _uploadIdsByKey[key] = id;
    final u = _MockUpload(
      id: id,
      kind: kind,
      name: source.name,
      mime: source.mime,
      size: size,
      durationMs: source.durationMs,
      expiresAt: _now().add(uploadTtl),
    );
    _uploads[id] = u;
    return UploadedFile.fromJson(_uploadBody(id, u, source, kind, size));
  }

  Map<String, Object?> _uploadBody(
    String id,
    _MockUpload? u,
    UploadSource source,
    AttachmentKind kind,
    int size,
  ) => {
    'api_contract_version': contractVersion,
    'upload_id': id,
    'kind': kind.wire,
    'mime': source.mime,
    'name': source.name,
    'size': size,
    'sha256': List.filled(64, 'a').join(),
    'expires_at': (u?.expiresAt ?? _now().add(uploadTtl))
        .toUtc()
        .toIso8601String(),
  };

  @override
  Future<void> deleteUpload(String uploadId) async {
    await _precheck();
    await _requireDevice();
    final u = _uploads[uploadId];
    if (u == null) {
      // Titipan yang pernah ada lalu terbuang tetap `204` (R12).
      if (_uploadIdsByKey.containsValue(uploadId)) return;
      throw _error(404, 'not_found', 'Data tidak ditemukan.');
    }
    if (u.attached) {
      throw _error(
        409,
        'upload_attached',
        'Berkas sudah dipakai di pesan lain.',
      );
    }
    _uploads.remove(uploadId);
  }

  /// Memeriksa titipan untuk satu pesan: aturan satu-jenis (§4.2) lalu
  /// kedaluwarsa (`410`) dan sudah terpakai (`409`). Tidak mengikat apa pun.
  List<_MockUpload> _claimUploads(List<String> ids) {
    if (ids.isEmpty) return const [];
    final found = <_MockUpload>[];
    for (final id in ids) {
      final u = _uploads[id];
      if (u == null) {
        if (_uploadIdsByKey.containsValue(id)) {
          throw _error(
            410,
            'upload_expired',
            'Berkas sudah kedaluwarsa. Pilih ulang berkasnya.',
          );
        }
        throw _error(404, 'not_found', 'Data tidak ditemukan.');
      }
      if (u.expired || !_now().isBefore(u.expiresAt)) {
        throw _error(
          410,
          'upload_expired',
          'Berkas sudah kedaluwarsa. Pilih ulang berkasnya.',
        );
      }
      if (u.attached) {
        throw _error(
          409,
          'upload_attached',
          'Berkas sudah dipakai di pesan lain.',
        );
      }
      found.add(u);
    }
    final kinds = {for (final u in found) u.kind};
    final images = kinds.length == 1 && kinds.first == AttachmentKind.image;
    final valid = images
        ? found.length <= limits.maxImagesPerMessage
        : found.length == 1;
    if (!valid || ids.toSet().length != ids.length) {
      throw _error(422, 'invalid_request', 'Permintaan tidak valid.');
    }
    return found;
  }

  static AttachmentKind? _kindForMime(String mime) {
    final m = mime.toLowerCase();
    if (m == 'application/pdf') return AttachmentKind.pdf;
    if (const {
      'image/jpeg',
      'image/png',
      'image/webp',
      'image/heic',
    }.contains(m)) {
      return AttachmentKind.image;
    }
    if (const {
      'text/csv',
      'application/vnd.ms-excel',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    }.contains(m)) {
      return AttachmentKind.spreadsheet;
    }
    if (const {
      'audio/mp4',
      'audio/ogg',
      'audio/mpeg',
      'audio/webm',
    }.contains(m)) {
      return AttachmentKind.audio;
    }
    return null;
  }

  void _requireChat(MockScenario scenario) {
    if (scenario == MockScenario.chatUnavailable) {
      throw ApiFailure.fromHttpError(503, {
        'code': 'chat_unavailable',
        'safe_message': 'Chat belum tersedia.',
        'correlation_id': 'corr-demo-503',
        'retryable': false,
      });
    }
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

  static String _fingerprint(SubmitMessageRequest r) => [
    r.conversationId,
    r.text,
    r.replyToMessageId ?? '',
    ...r.attachmentIds,
  ].join('\u0000');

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

enum _JobKind { ok, fail, malformed, slow, confirm, confirmExpired, timeout }

class _MockJob {
  _MockJob({
    required this.id,
    required this.text,
    required this.kind,
    this.replyTo,
    this.attachments = const [],
  });

  final String id;
  final String text;
  final List<Map<String, Object?>> attachments;
  final String? replyTo;
  final _JobKind kind;
  String status = 'queued';
  int polls = 0;
  bool outcomeUnknown = false;
  String? errorCode;
  String? assistantId;
  DateTime? confirmationExpiresAt;

  bool get isFinal => switch (status) {
    'queued' || 'running' || 'cancel_requested' => false,
    _ => true,
  };
}

class _MockMessage {
  _MockMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.jobId,
    this.replyTo,
    this.confirmation,
    this.attachments = const [],
  });

  final List<Map<String, Object?>> attachments;
  final String id;
  final MessageRole role;
  final String text;
  final DateTime createdAt;
  final String? jobId;
  final String? replyTo;
  final Map<String, Object?>? confirmation;
}

class _MockUpload {
  _MockUpload({
    required this.id,
    required this.kind,
    required this.name,
    required this.mime,
    required this.size,
    required this.expiresAt,
    this.durationMs,
  });

  final String id;
  final AttachmentKind kind;
  final String name;
  final String mime;
  final int size;
  final int? durationMs;
  final DateTime expiresAt;
  bool attached = false;
  bool expired = false;

  /// Metadata seperti `attachment_payload` gateway: tanpa id atau sha256.
  Map<String, Object?> get metadata => {
    'kind': kind.wire,
    'name': name,
    'size': size,
    'mime': mime,
    'duration_ms': ?durationMs,
  };
}
