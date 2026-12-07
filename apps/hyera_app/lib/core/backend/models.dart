import '../api/api_failure.dart';
import '../api/json_reader.dart';

/// Model kontrak `/api/v1` (draft: docs/app/api-v1-contract-draft.md).
/// Semua `fromJson` ketat: field hilang/tipe salah → ApiFailure.

class HealthStatus {
  const HealthStatus({required this.apiContractVersion, required this.status});

  factory HealthStatus.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json);
    return HealthStatus(
      apiContractVersion: r.contractVersion(),
      status: r.string('status'),
    );
  }

  final String apiContractVersion;
  final String status;
}

class Capabilities {
  const Capabilities({
    required this.textChat,
    required this.attachments,
    required this.pushNotifications,
  });

  factory Capabilities._fromReader(JsonReader r) => Capabilities(
    textChat: r.boolean('text_chat'),
    attachments: r.boolean('attachments'),
    pushNotifications: r.boolean('push_notifications'),
  );

  final bool textChat;
  final bool attachments;
  final bool pushNotifications;
}

/// Perangkat yang sedang login (dari `me`).
class DeviceInfo {
  const DeviceInfo({
    required this.deviceId,
    required this.deviceName,
    required this.enrolledAt,
    required this.expiresAt,
  });

  factory DeviceInfo._fromReader(JsonReader r) => DeviceInfo(
    deviceId: r.string('device_id'),
    deviceName: r.string('device_name'),
    enrolledAt: r.dateTime('enrolled_at'),
    expiresAt: r.dateTime('expires_at'),
  );

  final String deviceId;
  final String deviceName;
  final DateTime enrolledAt;
  final DateTime expiresAt;
}

/// Respons `GET /api/v1/me` (gateway-v0.1-design.md §6).
class Me {
  const Me({
    required this.apiContractVersion,
    required this.displayName,
    required this.device,
    required this.capabilities,
  });

  factory Me.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json);
    return Me(
      apiContractVersion: r.contractVersion(),
      displayName: r.object('user').string('display_name'),
      device: DeviceInfo._fromReader(r.object('device')),
      capabilities: Capabilities._fromReader(r.object('capabilities')),
    );
  }

  final String apiContractVersion;
  final String displayName;
  final DeviceInfo device;
  final Capabilities capabilities;
}

/// Body `POST /api/v1/auth/enroll`. Tidak memuat identitas pengguna.
class EnrollRequest {
  const EnrollRequest({
    required this.pairingCode,
    required this.deviceName,
    required this.appVersion,
  });

  /// 8 karakter Crockford yang sudah dinormalisasi (tanpa strip).
  final String pairingCode;
  final String deviceName;
  final String appVersion;

  Map<String, Object?> toJson() => {
    'pairing_code': pairingCode,
    'device_name': deviceName,
    'platform': 'android',
    'app_version': appVersion,
  };
}

/// Respons `POST /api/v1/auth/enroll`. [accessToken] hanya boleh disimpan
/// ke `TokenStore`; tidak pernah dicetak.
class EnrollResult {
  const EnrollResult({
    required this.apiContractVersion,
    required this.accessToken,
    required this.deviceId,
    required this.expiresAt,
  });

  factory EnrollResult.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json);
    final version = r.contractVersion();
    if (r.string('token_type') != 'Bearer') {
      throw ApiFailure.invalidResponse();
    }
    return EnrollResult(
      apiContractVersion: version,
      accessToken: r.string('access_token'),
      deviceId: r.string('device_id'),
      expiresAt: r.dateTime('expires_at'),
    );
  }

  final String apiContractVersion;
  final String accessToken;
  final String deviceId;
  final DateTime expiresAt;

  /// Sengaja tidak memuat token.
  @override
  String toString() => 'EnrollResult(device_id: $deviceId)';
}

/// Respons `POST /api/v1/auth/logout`.
class LogoutResult {
  const LogoutResult({required this.apiContractVersion});

  factory LogoutResult.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json);
    final version = r.contractVersion();
    if (r.string('status') != 'logged_out') throw ApiFailure.invalidResponse();
    return LogoutResult(apiContractVersion: version);
  }

  final String apiContractVersion;
}

/// Body `POST /api/v1/messages`. Identitas, channel, dan session key
/// **tidak** dikirim client; server yang mengisinya (ADR-APP-003).
class SubmitMessageRequest {
  const SubmitMessageRequest({
    required this.clientMessageId,
    required this.text,
    this.conversationId = 'personal-default',
    this.replyToMessageId,
  });

  final String clientMessageId;
  final String conversationId;
  final String text;
  final String? replyToMessageId;

  Map<String, Object?> toJson() => {
    'client_message_id': clientMessageId,
    'conversation_id': conversationId,
    'type': 'text',
    'text': text,
    'reply_to_message_id': replyToMessageId,
  };
}

/// Status job (ADR-APP-004). Nilai tak dikenal tidak membuat crash;
/// dipetakan ke [unknown].
enum JobStatus {
  queued('queued'),
  running('running'),
  awaitingConfirmation('awaiting_confirmation'),
  cancelRequested('cancel_requested'),
  succeeded('succeeded'),
  partial('partial'),
  failed('failed'),
  cancelled('cancelled'),
  unknown('unknown');

  const JobStatus(this.wire);

  final String wire;

  static JobStatus parse(String value) => JobStatus.values.firstWhere(
    (s) => s.wire == value && s != JobStatus.unknown,
    orElse: () => JobStatus.unknown,
  );

  /// Status di mana polling berhenti. `awaiting_confirmation` dan
  /// `unknown` juga menghentikan polling di App v0.1 (belum ada UI
  /// konfirmasi; status asing tidak ditebak).
  bool get stopsPolling => switch (this) {
    queued || running || cancelRequested => false,
    _ => true,
  };
}

/// Respons `202 Accepted` dari submit pesan.
class JobAccepted {
  const JobAccepted({
    required this.apiContractVersion,
    required this.requestId,
    required this.messageId,
    required this.jobId,
    required this.status,
    required this.statusUrl,
  });

  factory JobAccepted.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json);
    return JobAccepted(
      apiContractVersion: r.contractVersion(),
      requestId: r.string('request_id'),
      messageId: r.string('message_id'),
      jobId: r.string('job_id'),
      status: JobStatus.parse(r.string('status')),
      statusUrl: r.string('status_url'),
    );
  }

  final String apiContractVersion;
  final String requestId;
  final String messageId;
  final String jobId;
  final JobStatus status;
  final String statusUrl;
}

class JobResult {
  const JobResult({
    required this.assistantMessageId,
    required this.text,
    this.sourceStatus,
  });

  final String assistantMessageId;
  final String text;

  /// `ok` / `partial` / `empty_source` / `error` dari server, ditampilkan
  /// apa adanya; tidak dihitung di client.
  final String? sourceStatus;
}

class JobError {
  const JobError({
    required this.code,
    required this.safeMessage,
    required this.retryable,
    this.correlationId,
  });

  final String code;
  final String safeMessage;
  final bool retryable;
  final String? correlationId;
}

/// Pratinjau konfirmasi (gateway-v0.2-design.md §4.2, §4.7). Hanya untuk
/// ditampilkan: App tidak pernah mengirim [confirmationId] balik; tombol
/// Ya/Batal mengirim pesan biasa.
class Confirmation {
  const Confirmation({
    required this.summary,
    required this.expiresAt,
    required this.actionType,
    this.confirmationId,
  });

  factory Confirmation._fromReader(JsonReader r) => Confirmation(
    summary: r.string('summary'),
    expiresAt: r.dateTime('expires_at'),
    actionType: r.string('action_type'),
    confirmationId: r.optionalString('confirmation_id'),
  );

  final String summary;
  final DateTime expiresAt;
  final String actionType;

  /// Informasi saja.
  final String? confirmationId;

  bool isExpiredAt(DateTime now) => !now.isBefore(expiresAt);
}

/// Respons `GET /api/v1/jobs/{id}`.
class Job {
  const Job({
    required this.apiContractVersion,
    required this.jobId,
    required this.status,
    this.result,
    this.error,
    this.confirmation,
    this.outcomeUnknown = false,
    this.retryAfterMs,
  });

  factory Job.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json);
    final version = r.contractVersion();
    final status = JobStatus.parse(r.string('status'));
    final result = r.optionalObject('result');
    final error = r.optionalObject('error');
    final confirmation = r.optionalObject('confirmation');
    final unknownFlag = json['outcome_unknown'];
    if (unknownFlag != null && unknownFlag is! bool) {
      throw ApiFailure.invalidResponse();
    }
    // Field wajib per status (§4.7). Hilang → error aman, bukan tebakan.
    if (_needsResult.contains(status) && result == null) {
      throw ApiFailure.invalidResponse();
    }
    if (status == JobStatus.awaitingConfirmation && confirmation == null) {
      throw ApiFailure.invalidResponse();
    }
    if (_needsError.contains(status) && error == null) {
      throw ApiFailure.invalidResponse();
    }
    return Job(
      apiContractVersion: version,
      jobId: r.string('job_id'),
      status: status,
      retryAfterMs: r.optionalInt('retry_after_ms'),
      outcomeUnknown: unknownFlag == true,
      result: result == null
          ? null
          : JobResult(
              assistantMessageId: result.string('assistant_message_id'),
              text: result.string('text'),
              sourceStatus: result.optionalString('source_status'),
            ),
      confirmation: confirmation == null
          ? null
          : Confirmation._fromReader(confirmation),
      error: error == null
          ? null
          : JobError(
              code: error.string('code'),
              safeMessage: _safeMessage(error),
              retryable: error.boolean('retryable'),
              correlationId: error.optionalString('correlation_id'),
            ),
    );
  }

  /// `safe_message` kosong → pesan aman bawaan untuk kode itu (§4.7 Revisi 1).
  static String _safeMessage(JsonReader error) {
    final code = error.string('code');
    final raw = error.json['safe_message'];
    if (raw is String && raw.trim().isNotEmpty) return raw;
    if (raw == null || raw is String) {
      return ApiFailure.fromCode(code).safeMessage;
    }
    throw ApiFailure.invalidResponse();
  }

  static const _needsResult = {
    JobStatus.succeeded,
    JobStatus.partial,
    JobStatus.awaitingConfirmation,
  };
  static const _needsError = {JobStatus.failed, JobStatus.cancelled};

  final String apiContractVersion;
  final String jobId;
  final JobStatus status;
  final JobResult? result;
  final JobError? error;
  final Confirmation? confirmation;

  /// `true` bila job sempat berjalan lalu timeout/dibatalkan sehingga aksi
  /// tulis mungkin sudah terjadi (§4.2).
  final bool outcomeUnknown;
  final int? retryAfterMs;
}

/// Respons `POST /api/v1/jobs/{id}/cancel` (§4.7).
class CancelResult {
  const CancelResult({
    required this.apiContractVersion,
    required this.jobId,
    required this.status,
  });

  factory CancelResult.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json);
    return CancelResult(
      apiContractVersion: r.contractVersion(),
      jobId: r.string('job_id'),
      status: JobStatus.parse(r.string('status')),
    );
  }

  final String apiContractVersion;
  final String jobId;
  final JobStatus status;
}

enum MessageRole {
  user('user'),
  assistant('assistant');

  const MessageRole(this.wire);

  final String wire;
}

/// Satu pesan di riwayat (§4.4, §4.7 Revisi 1). Teks sudah bersih dari
/// server; ditampilkan apa adanya.
class HistoryMessage {
  const HistoryMessage({
    required this.messageId,
    required this.role,
    required this.text,
    required this.createdAt,
    this.jobId,
    this.replyToMessageId,
    this.confirmation,
  });

  factory HistoryMessage._fromReader(JsonReader r) {
    final roleWire = r.string('role');
    final role = MessageRole.values
        .where((v) => v.wire == roleWire)
        .firstOrNull;
    if (role == null) throw ApiFailure.invalidResponse();
    final confirmation = r.optionalObject('confirmation');
    // Item user tidak pernah memuat konfirmasi (§4.7).
    if (role == MessageRole.user && confirmation != null) {
      throw ApiFailure.invalidResponse();
    }
    return HistoryMessage(
      messageId: r.string('message_id'),
      role: role,
      text: r.string('text'),
      createdAt: r.dateTime('created_at'),
      jobId: r.optionalString('job_id'),
      replyToMessageId: r.optionalString('reply_to_message_id'),
      confirmation: confirmation == null
          ? null
          : Confirmation._fromReader(confirmation),
    );
  }

  final String messageId;
  final MessageRole role;
  final String text;
  final DateTime createdAt;
  final String? jobId;
  final String? replyToMessageId;
  final Confirmation? confirmation;
}

/// Respons `GET /api/v1/conversations/personal-default/messages`.
/// [items] terbaru dulu; [nextCursor] opak, `null` bila tidak ada halaman lagi.
class MessagePage {
  const MessagePage({
    required this.apiContractVersion,
    required this.items,
    required this.nextCursor,
  });

  factory MessagePage.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json);
    final version = r.contractVersion();
    final raw = json['items'];
    if (raw is! List<Object?>) throw ApiFailure.invalidResponse();
    final items = <HistoryMessage>[];
    for (final e in raw) {
      if (e is! Map<String, Object?>) throw ApiFailure.invalidResponse();
      items.add(HistoryMessage._fromReader(JsonReader(e)));
    }
    // `next_cursor` wajib ada (null atau string).
    if (!json.containsKey('next_cursor')) throw ApiFailure.invalidResponse();
    final cursor = r.optionalString('next_cursor');
    if (cursor != null && cursor.isEmpty) throw ApiFailure.invalidResponse();
    return MessagePage(
      apiContractVersion: version,
      items: items,
      nextCursor: cursor,
    );
  }

  final String apiContractVersion;
  final List<HistoryMessage> items;
  final String? nextCursor;
}
