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
    this.voiceNotes = false,
    this.financeRead = false,
  });

  factory Capabilities._fromReader(JsonReader r) => Capabilities(
    textChat: r.boolean('text_chat'),
    attachments: r.boolean('attachments'),
    pushNotifications: r.boolean('push_notifications'),
    // Server lama (sebelum gateway-v0.3.0) tidak mengirim field ini.
    voiceNotes: r.optionalBool('voice_notes') ?? false,
    // Server sebelum gateway-v0.4.0 tidak mengirim field ini.
    financeRead: r.optionalBool('finance_read') ?? false,
  );

  final bool textChat;
  final bool attachments;
  final bool pushNotifications;
  final bool voiceNotes;
  final bool financeRead;
}

/// Batas unggah dari `me.limits` (gateway-v0.3-design.md §4.4). Angka dari
/// server; [fallback] hanya cadangan bila server lama tidak mengirimnya.
class UploadLimits {
  const UploadLimits({
    required this.maxUploadBytes,
    required this.maxImagesPerMessage,
  });

  factory UploadLimits._fromReader(JsonReader r) {
    final bytes = r.integer('max_upload_bytes');
    final images = r.integer('max_images_per_message');
    if (bytes < 1 || images < 1) throw ApiFailure.invalidResponse();
    return UploadLimits(maxUploadBytes: bytes, maxImagesPerMessage: images);
  }

  /// 20 MB per berkas, 5 foto per pesan (GW22).
  static const fallback = UploadLimits(
    maxUploadBytes: 20 * 1024 * 1024,
    maxImagesPerMessage: 5,
  );

  final int maxUploadBytes;
  final int maxImagesPerMessage;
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
    this.limits = UploadLimits.fallback,
  });

  factory Me.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json);
    return Me(
      apiContractVersion: r.contractVersion(),
      displayName: r.object('user').string('display_name'),
      device: DeviceInfo._fromReader(r.object('device')),
      capabilities: Capabilities._fromReader(r.object('capabilities')),
      limits: switch (r.optionalObject('limits')) {
        final l? => UploadLimits._fromReader(l),
        null => UploadLimits.fallback,
      },
    );
  }

  final String apiContractVersion;
  final String displayName;
  final DeviceInfo device;
  final Capabilities capabilities;
  final UploadLimits limits;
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

/// Jenis lampiran menurut server (gateway-v0.3-design.md §4.1). Nilai tak
/// dikenal dipetakan ke [other], tidak membuat crash.
enum AttachmentKind {
  pdf('pdf'),
  image('image'),
  spreadsheet('spreadsheet'),
  audio('audio'),
  other('other');

  const AttachmentKind(this.wire);

  final String wire;

  static AttachmentKind parse(String value) => AttachmentKind.values.firstWhere(
    (k) => k.wire == value,
    orElse: () => AttachmentKind.other,
  );
}

/// Metadata lampiran di riwayat dan job (§4.3, R13). Hanya metadata: berkas
/// sudah terhapus di server; App tidak bisa membuka atau mengunduhnya.
class Attachment {
  const Attachment({
    required this.kind,
    required this.name,
    required this.size,
    required this.mime,
    this.durationMs,
    this.transcript,
  });

  factory Attachment._fromReader(JsonReader r) => Attachment(
    kind: AttachmentKind.parse(r.string('kind')),
    name: r.string('name'),
    size: r.integer('size'),
    mime: r.string('mime'),
    durationMs: r.optionalInt('duration_ms'),
    transcript: r.optionalString('transcript'),
  );

  /// Daftar `attachments` opsional; tidak ada = kosong.
  static List<Attachment> listFrom(JsonReader r) {
    final raw = r.json['attachments'];
    if (raw == null) return const [];
    if (raw is! List<Object?>) throw ApiFailure.invalidResponse();
    return List.unmodifiable([
      for (final e in raw)
        if (e is Map<String, Object?>)
          Attachment._fromReader(JsonReader(e))
        else
          throw ApiFailure.invalidResponse(),
    ]);
  }

  final AttachmentKind kind;
  final String name;
  final int size;
  final String mime;

  /// Hanya untuk audio (R1).
  final int? durationMs;

  /// Transkrip voice note bila Core mengembalikannya.
  final String? transcript;
}

/// Respons `POST /api/v1/uploads` (`201`, atau `200` untuk pengulangan).
class UploadedFile {
  const UploadedFile({
    required this.uploadId,
    required this.kind,
    required this.mime,
    required this.name,
    required this.size,
    required this.sha256,
    required this.expiresAt,
  });

  factory UploadedFile.fromJson(Map<String, Object?> json) {
    final r = JsonReader(json);
    r.contractVersion();
    return UploadedFile(
      uploadId: r.string('upload_id'),
      kind: AttachmentKind.parse(r.string('kind')),
      mime: r.string('mime'),
      name: r.string('name'),
      size: r.integer('size'),
      sha256: r.string('sha256'),
      expiresAt: r.dateTime('expires_at'),
    );
  }

  final String uploadId;
  final AttachmentKind kind;
  final String mime;
  final String name;
  final int size;
  final String sha256;
  final DateTime expiresAt;
}

/// Berkas yang akan diunggah. Byte dibaca lewat [open] (aliran baru tiap
/// panggilan, agar Kirim ulang bisa membaca ulang); tidak pernah dimuat utuh
/// ke memori. [name] dan [mime] dari App, bukan dari pengirim.
class UploadSource {
  const UploadSource({
    required this.name,
    required this.mime,
    required this.size,
    required this.open,
    this.durationMs,
  });

  final String name;
  final String mime;
  final int size;
  final Stream<List<int>> Function() open;

  /// Hanya audio (`X-Audio-Duration-Ms`, 1–120000).
  final int? durationMs;
}

/// Pembatalan unggah yang sedang berjalan. Tidak bergantung pada dio.
class UploadCancelToken {
  bool _cancelled = false;
  final _listeners = <void Function()>[];

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final l in List.of(_listeners)) {
      l();
    }
  }

  /// Memanggil [listener] saat dibatalkan (langsung bila sudah).
  void onCancel(void Function() listener) {
    if (_cancelled) {
      listener();
    } else {
      _listeners.add(listener);
    }
  }
}

/// Body `POST /api/v1/messages`. Identitas, channel, dan session key
/// **tidak** dikirim client; server yang mengisinya (ADR-APP-003).
class SubmitMessageRequest {
  const SubmitMessageRequest({
    required this.clientMessageId,
    required this.text,
    this.conversationId = 'personal-default',
    this.replyToMessageId,
    this.attachmentIds = const [],
    this.voice = false,
  });

  final String clientMessageId;
  final String conversationId;
  final String text;
  final String? replyToMessageId;

  /// `upload_id` hasil `POST /uploads`. Kosong = pesan teks biasa.
  final List<String> attachmentIds;

  /// Tepat 1 audio rekaman tombol mic App (D9, §4.4b R8).
  final bool voice;

  /// `text` bila tanpa lampiran; `voice` untuk rekaman mic App (tepat 1
  /// lampiran); selain itu `attachment` (§4.4b R8).
  String get type => attachmentIds.isEmpty
      ? 'text'
      : voice && attachmentIds.length == 1
      ? 'voice'
      : 'attachment';

  /// `attachments` hanya ada bila ada lampiran, jadi badan pesan teks tidak
  /// berubah (R9).
  Map<String, Object?> toJson() => {
    'client_message_id': clientMessageId,
    'conversation_id': conversationId,
    'type': type,
    'text': text,
    'reply_to_message_id': replyToMessageId,
    if (attachmentIds.isNotEmpty) 'attachments': attachmentIds,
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
    this.attachments = const [],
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
      attachments: Attachment.listFrom(r),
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

  /// Metadata lampiran pesan owner (R13); kosong untuk job teks.
  final List<Attachment> attachments;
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
    this.attachments = const [],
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
      attachments: Attachment.listFrom(r),
    );
  }

  final String messageId;
  final MessageRole role;
  final String text;
  final DateTime createdAt;
  final String? jobId;
  final String? replyToMessageId;
  final Confirmation? confirmation;

  /// Metadata saja (§4.3). `text` bisa berisi label pengganti R5 bila pesan
  /// berlampiran tanpa teks; lihat [Attachment].
  final List<Attachment> attachments;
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
