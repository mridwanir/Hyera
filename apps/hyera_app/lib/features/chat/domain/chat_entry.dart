/// Status tampilan satu pesan di layar Chat. Hanya mencerminkan status dari
/// backend (mock); tidak ada keputusan bisnis di client.
enum ChatEntryStatus { sending, queued, running, done, error }

class ChatEntry {
  const ChatEntry({
    required this.clientMessageId,
    required this.text,
    required this.status,
    this.jobId,
    this.replyText,
    this.sourceStatus,
    this.partial = false,
    this.errorMessage,
    this.correlationId,
    this.canResend = false,
  });

  /// ID stabil pesan, sekaligus `Idempotency-Key`.
  final String clientMessageId;
  final String text;
  final ChatEntryStatus status;
  final String? jobId;
  final String? replyText;
  final String? sourceStatus;
  final bool partial;
  final String? errorMessage;
  final String? correlationId;

  /// Boleh dikirim ulang dengan key yang sama (gagal sebelum ada job).
  final bool canResend;

  ChatEntry copyWith({
    ChatEntryStatus? status,
    String? jobId,
    String? replyText,
    String? sourceStatus,
    bool? partial,
    String? errorMessage,
    String? correlationId,
    bool? canResend,
  }) => ChatEntry(
    clientMessageId: clientMessageId,
    text: text,
    status: status ?? this.status,
    jobId: jobId ?? this.jobId,
    replyText: replyText ?? this.replyText,
    sourceStatus: sourceStatus ?? this.sourceStatus,
    partial: partial ?? this.partial,
    errorMessage: errorMessage ?? this.errorMessage,
    correlationId: correlationId ?? this.correlationId,
    canResend: canResend ?? this.canResend,
  );
}
