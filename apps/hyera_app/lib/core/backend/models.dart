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

class Me {
  const Me({
    required this.apiContractVersion,
    required this.displayName,
    required this.capabilities,
  });

  factory Me.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json);
    return Me(
      apiContractVersion: r.contractVersion(),
      displayName: r.object('user').string('display_name'),
      capabilities: Capabilities._fromReader(r.object('capabilities')),
    );
  }

  final String apiContractVersion;
  final String displayName;
  final Capabilities capabilities;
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

/// Respons `GET /api/v1/jobs/{id}`.
class Job {
  const Job({
    required this.apiContractVersion,
    required this.jobId,
    required this.status,
    this.result,
    this.error,
    this.retryAfterMs,
  });

  factory Job.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json);
    final result = r.optionalObject('result');
    final error = r.optionalObject('error');
    return Job(
      apiContractVersion: r.contractVersion(),
      jobId: r.string('job_id'),
      status: JobStatus.parse(r.string('status')),
      retryAfterMs: r.optionalInt('retry_after_ms'),
      result: result == null
          ? null
          : JobResult(
              assistantMessageId: result.string('assistant_message_id'),
              text: result.string('text'),
              sourceStatus: result.optionalString('source_status'),
            ),
      error: error == null
          ? null
          : JobError(
              code: error.string('code'),
              safeMessage: error.string('safe_message'),
              retryable: error.boolean('retryable'),
              correlationId: error.optionalString('correlation_id'),
            ),
    );
  }

  final String apiContractVersion;
  final String jobId;
  final JobStatus status;
  final JobResult? result;
  final JobError? error;
  final int? retryAfterMs;
}
