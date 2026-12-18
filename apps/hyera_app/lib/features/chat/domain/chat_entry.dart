import '../../../core/api/api_failure.dart';
import '../../../core/backend/models.dart';
import '../attachments/attachment_models.dart';

/// Status tampilan satu giliran di layar Chat. Hanya mencerminkan status
/// dari backend; tidak ada keputusan bisnis di client.
enum ChatEntryStatus {
  sending,
  queued,
  running,
  done,
  error,

  /// Status job tidak diketahui (status asing atau batas polling lewat).
  /// Bukan kegagalan dan bukan keberhasilan; riwayat bisa menjelaskan.
  unknown,

  /// Job dibatalkan (user menghentikan penantian atau server membatalkan).
  cancelled,
}

/// Status yang **dilihat** pengguna per pesan (app-design-v1.1 D1). Seluruhnya
/// diturunkan dari [ChatEntryStatus] + data kontrak yang sudah ada; tidak ada
/// field kontrak baru.
enum MessageDisplayStatus {
  /// Belum ada `202`.
  sending,

  /// `202` diterima, job `queued`.
  accepted,

  /// Job `running`.
  running,

  /// User menekan Hentikan, menunggu status akhir server.
  stopping,

  /// Gagal sebelum `202`: pesan belum (pasti) sampai ke server.
  sendFailed,

  /// Job `failed` dengan `outcome_unknown: false`: hasil pasti tidak terjadi.
  processFailed,

  /// `outcome_unknown: true`, status `unknown`, batas polling, atau status
  /// pesan yang sudah diterima tidak bisa dipastikan.
  uncertain,

  /// Job `cancelled` dengan `outcome_unknown: false`.
  cancelled,
}

/// Jawaban yang sudah dikirim App untuk kartu konfirmasi.
enum ConfirmationAnswer { yes, no }

/// Satu giliran: pesan user + jawaban asisten (bila ada).
class ChatEntry {
  const ChatEntry({
    required this.clientMessageId,
    required this.text,
    required this.status,
    this.messageId,
    this.jobId,
    this.replyText,
    this.assistantMessageId,
    this.sourceStatus,
    this.partial = false,
    this.errorMessage,
    this.correlationId,
    this.canResend = false,
    this.confirmation,
    this.confirmationAnswer,
    this.answerOf,
    this.replyToMessageId,
    this.outcomeUnknown = false,
    this.cancelRequested = false,
    this.notice,
    this.createdAt,
    this.replyAt,
    this.fromHistory = false,
    this.errorCode,
    this.resendAfter,
    this.processFailed = false,
    this.attachments = const [],
    this.upload,
  });

  /// ID stabil pesan, sekaligus `Idempotency-Key`. Untuk entri dari riwayat:
  /// `srv-<message_id>`.
  final String clientMessageId;

  /// Teks user. Kosong bila entri hanya berisi jawaban asisten.
  final String text;
  final ChatEntryStatus status;

  /// `message_id` pesan user dari server (setelah `202` atau dari riwayat).
  final String? messageId;
  final String? jobId;
  final String? replyText;
  final String? assistantMessageId;
  final String? sourceStatus;
  final bool partial;
  final String? errorMessage;
  final String? correlationId;

  /// Boleh dikirim ulang dengan key yang sama (gagal sebelum `202`).
  final bool canResend;

  /// Pratinjau konfirmasi pada jawaban asisten. App tidak pernah mengirim
  /// `confirmation_id`; tombol hanya mengirim pesan biasa.
  final Confirmation? confirmation;

  /// Jawaban yang sudah dikirim untuk kartu ini (tombol nonaktif).
  final ConfirmationAnswer? confirmationAnswer;

  /// Pada entri jawaban "ya"/"batal": `clientMessageId` entri pratinjau.
  final String? answerOf;
  final String? replyToMessageId;

  /// Hasil tidak pasti: aksi tulis mungkin sudah terjadi (§4.2).
  final bool outcomeUnknown;

  /// User menekan Hentikan; menunggu server menjadikannya `cancelled`.
  final bool cancelRequested;

  /// Pesan singkat non-fatal (mis. gagal menghentikan).
  final String? notice;
  final DateTime? createdAt;

  /// Waktu jawaban HYERA (W1): dari riwayat server; untuk jawaban yang baru
  /// datang, jam HP saat jawaban diterima.
  final DateTime? replyAt;
  final bool fromHistory;

  /// Kode [ApiFailure] untuk kegagalan sebelum `202` (memilih kalimat
  /// penjelas: tanpa koneksi / terlalu banyak pesan). Tidak pernah tampil.
  final String? errorCode;

  /// `429` + `Retry-After`: kirim ulang baru boleh pada/sesudah waktu ini
  /// (jam [chatClockProvider]).
  final DateTime? resendAfter;

  /// Server memastikan job `failed` (bukan sekadar status tidak terbaca).
  final bool processFailed;

  /// Lampiran pesan ini (D8): salinan lokal selama belum `202`, selebihnya
  /// metadata dari server.
  final List<ChatAttachment> attachments;

  /// Kemajuan unggah byte nyata; `null` bila tidak sedang mengunggah.
  final UploadProgress? upload;

  /// Batal tersedia selama berkas masih diunggah (sebelum `POST /messages`).
  bool get canCancelUpload =>
      status == ChatEntryStatus.sending && upload != null;

  /// Gagal sebelum `202` dan lampiran (bukan teks saja) ikut gagal.
  bool get hasAttachments => attachments.isNotEmpty;

  /// Status tampilan D1. `null` = tanpa label: pesan selesai (R1), pesan
  /// riwayat yang aktif/selesai (K-1 tidak dikerjakan), atau entri yang
  /// hanya berisi jawaban asisten.
  MessageDisplayStatus? get displayStatus {
    switch (status) {
      case ChatEntryStatus.done:
        return null;
      case ChatEntryStatus.sending:
        return fromHistory ? null : MessageDisplayStatus.sending;
      case ChatEntryStatus.queued:
        return fromHistory ? null : MessageDisplayStatus.accepted;
      case ChatEntryStatus.running:
        if (fromHistory) return null;
        return cancelRequested
            ? MessageDisplayStatus.stopping
            : MessageDisplayStatus.running;
      case ChatEntryStatus.error:
        if (jobId == null && messageId == null) {
          return MessageDisplayStatus.sendFailed;
        }
        return processFailed && !outcomeUnknown
            ? MessageDisplayStatus.processFailed
            : MessageDisplayStatus.uncertain;
      case ChatEntryStatus.unknown:
        return MessageDisplayStatus.uncertain;
      case ChatEntryStatus.cancelled:
        return outcomeUnknown
            ? MessageDisplayStatus.uncertain
            : MessageDisplayStatus.cancelled;
    }
  }

  /// Composer terkunci selama ada entri aktif.
  bool get isActive =>
      status == ChatEntryStatus.sending ||
      status == ChatEntryStatus.queued ||
      status == ChatEntryStatus.running;

  /// D6: jawaban HYERA ini bisa dibalas. Hanya jawaban yang punya
  /// `assistant_message_id` server; pratinjau konfirmasi tidak (dijawab lewat
  /// tombol Ya/Batal, keputusan Fase 0 usul 2).
  bool get canReply =>
      status == ChatEntryStatus.done &&
      replyText != null &&
      assistantMessageId != null &&
      confirmation == null;

  /// D2 baris `404` (F-APP-23): server menolak sebelum `202` karena pesan
  /// yang dibalas tidak ditemukan. Jawaban Ya/Batal dikecualikan (usul 1):
  /// "ya" tanpa kutipan tidak boleh dikirim.
  bool get isReplyTargetMissing =>
      status == ChatEntryStatus.error &&
      jobId == null &&
      messageId == null &&
      replyToMessageId != null &&
      answerOf == null &&
      errorCode == ApiErrorCode.notFound;

  /// Hanya job yang sudah diterima server (ada [jobId]) yang bisa dihentikan.
  bool get canCancel => isActive && jobId != null && !cancelRequested;

  /// Kartu konfirmasi masih bisa dijawab (belum dijawab, belum kedaluwarsa).
  bool canAnswerConfirmation(DateTime now) =>
      status == ChatEntryStatus.done &&
      confirmation != null &&
      confirmationAnswer == null &&
      assistantMessageId != null &&
      !confirmation!.isExpiredAt(now);

  ChatEntry copyWith({
    String? clientMessageId,
    ChatEntryStatus? status,
    String? messageId,
    String? jobId,
    String? replyText,
    DateTime? replyAt,
    String? assistantMessageId,
    String? sourceStatus,
    bool? partial,
    String? errorMessage,
    String? correlationId,
    bool? canResend,
    bool clearError = false,
    Confirmation? confirmation,
    ConfirmationAnswer? confirmationAnswer,
    bool clearConfirmationAnswer = false,
    bool? outcomeUnknown,
    bool? cancelRequested,
    String? notice,
    bool clearNotice = false,
    String? errorCode,
    DateTime? resendAfter,
    bool? processFailed,
    List<ChatAttachment>? attachments,
    UploadProgress? upload,
    bool clearUpload = false,
  }) => ChatEntry(
    clientMessageId: clientMessageId ?? this.clientMessageId,
    text: text,
    status: status ?? this.status,
    messageId: messageId ?? this.messageId,
    jobId: jobId ?? this.jobId,
    replyText: replyText ?? this.replyText,
    assistantMessageId: assistantMessageId ?? this.assistantMessageId,
    sourceStatus: sourceStatus ?? this.sourceStatus,
    partial: partial ?? this.partial,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    correlationId: clearError ? null : correlationId ?? this.correlationId,
    canResend: clearError ? false : canResend ?? this.canResend,
    confirmation: confirmation ?? this.confirmation,
    confirmationAnswer: clearConfirmationAnswer
        ? null
        : confirmationAnswer ?? this.confirmationAnswer,
    answerOf: answerOf,
    replyToMessageId: replyToMessageId,
    outcomeUnknown: outcomeUnknown ?? this.outcomeUnknown,
    cancelRequested: cancelRequested ?? this.cancelRequested,
    notice: clearNotice ? null : notice ?? this.notice,
    createdAt: createdAt,
    replyAt: replyAt ?? this.replyAt,
    fromHistory: fromHistory,
    errorCode: clearError ? null : errorCode ?? this.errorCode,
    resendAfter: clearError ? null : resendAfter ?? this.resendAfter,
    processFailed: clearError ? false : processFailed ?? this.processFailed,
    attachments: attachments ?? this.attachments,
    upload: clearUpload ? null : upload ?? this.upload,
  );
}

/// Status pemuatan riwayat (terpisah dari daftar entri).
class ChatMeta {
  const ChatMeta({
    this.loadingHistory = false,
    this.loadingOlder = false,
    this.historyLoaded = false,
    this.hasOlder = false,
    this.historyError,
    this.chatUnavailable = false,
  });

  final bool loadingHistory;
  final bool loadingOlder;
  final bool historyLoaded;
  final bool hasOlder;
  final String? historyError;

  /// Server membalas `503 chat_unavailable` → tampilan "Chat belum tersedia".
  final bool chatUnavailable;

  ChatMeta copyWith({
    bool? loadingHistory,
    bool? loadingOlder,
    bool? historyLoaded,
    bool? hasOlder,
    String? historyError,
    bool clearHistoryError = false,
    bool? chatUnavailable,
  }) => ChatMeta(
    loadingHistory: loadingHistory ?? this.loadingHistory,
    loadingOlder: loadingOlder ?? this.loadingOlder,
    historyLoaded: historyLoaded ?? this.historyLoaded,
    hasOlder: hasOlder ?? this.hasOlder,
    historyError: clearHistoryError ? null : historyError ?? this.historyError,
    chatUnavailable: chatUnavailable ?? this.chatUnavailable,
  );
}
