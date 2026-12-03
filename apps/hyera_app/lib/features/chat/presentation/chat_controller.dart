import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/ids.dart';
import '../../../core/backend/models.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/session/session_controller.dart';
import '../domain/chat_entry.dart';

/// Kebijakan polling job (bisa di-override di test).
class PollPolicy {
  const PollPolicy({
    this.initialDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 5),
    this.maxAttempts = 30,
  });

  final Duration initialDelay;
  final Duration maxDelay;
  final int maxAttempts;

  /// Jeda sebelum percobaan ke-[attempt] (mulai 0): hormati
  /// `retry_after_ms` dari server, selain itu backoff eksponensial.
  Duration delayFor(int attempt, int? retryAfterMs) {
    if (retryAfterMs != null && retryAfterMs >= 0) {
      return Duration(milliseconds: min(retryAfterMs, maxDelay.inMilliseconds));
    }
    final ms = initialDelay.inMilliseconds * pow(2, attempt);
    return Duration(milliseconds: min(ms.toInt(), maxDelay.inMilliseconds));
  }
}

final pollPolicyProvider = Provider<PollPolicy>((ref) => const PollPolicy());

/// Pembuat ID pesan client (bisa di-override di test).
final clientMessageIdFactoryProvider = Provider<String Function()>(
  (ref) => newClientMessageId,
);

/// State percakapan in-memory (tanpa cache lokal, ADR-APP-005).
class ChatController extends Notifier<List<ChatEntry>> {
  @override
  List<ChatEntry> build() {
    // Percakapan in-memory dikosongkan saat sesi berakhir
    // (logout / sesi dicabut).
    ref.listen(sessionProvider.select((s) => s.status), (_, next) {
      if (next == SessionStatus.signedOut) state = const [];
    });
    return const [];
  }

  /// Kirim pesan baru dengan `client_message_id` baru.
  Future<void> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final id = ref.read(clientMessageIdFactoryProvider)();
    state = [
      ...state,
      ChatEntry(
        clientMessageId: id,
        text: trimmed,
        status: ChatEntryStatus.sending,
      ),
    ];
    await _submit(id);
  }

  /// Kirim ulang pesan yang gagal sebelum ada job, dengan key **sama**,
  /// sehingga server (bila sudah menerima) tidak menggandakan pesan.
  Future<void> resend(String clientMessageId) async {
    final entry = _find(clientMessageId);
    if (entry == null || !entry.canResend) return;
    _update(
      clientMessageId,
      (e) => ChatEntry(
        clientMessageId: e.clientMessageId,
        text: e.text,
        status: ChatEntryStatus.sending,
      ),
    );
    await _submit(clientMessageId);
  }

  Future<void> _submit(String id) async {
    final entry = _find(id);
    if (entry == null) return;
    final repo = ref.read(hyeraRepositoryProvider);
    final JobAccepted accepted;
    try {
      accepted = await repo.submitMessage(
        SubmitMessageRequest(clientMessageId: id, text: entry.text),
      );
    } on ApiFailure catch (f) {
      if (!ref.mounted) return;
      _fail(id, f.safeMessage, f.correlationId, canResend: f.retryable);
      return;
    }
    if (!ref.mounted) return;
    _update(
      id,
      (e) =>
          e.copyWith(status: _statusOf(accepted.status), jobId: accepted.jobId),
    );
    await _poll(id, accepted.jobId);
  }

  Future<void> _poll(String id, String jobId) async {
    final repo = ref.read(hyeraRepositoryProvider);
    final policy = ref.read(pollPolicyProvider);
    int? retryAfterMs;
    for (var attempt = 0; attempt < policy.maxAttempts; attempt++) {
      await Future<void>.delayed(policy.delayFor(attempt, retryAfterMs));
      if (!ref.mounted) return;
      final Job job;
      try {
        job = await repo.getJob(jobId);
      } on ApiFailure catch (f) {
        if (!ref.mounted) return;
        // Pesan sudah diterima server; jangan sarankan kirim ulang buta.
        _fail(id, f.safeMessage, f.correlationId, canResend: false);
        return;
      }
      if (!ref.mounted) return;
      retryAfterMs = job.retryAfterMs;
      if (!job.status.stopsPolling) {
        _update(id, (e) => e.copyWith(status: _statusOf(job.status)));
        continue;
      }
      _finish(id, job);
      return;
    }
    if (!ref.mounted) return;
    _fail(
      id,
      'Status pesan belum diketahui. Cek lagi nanti; jangan kirim ulang.',
      null,
      canResend: false,
    );
  }

  void _finish(String id, Job job) {
    switch (job.status) {
      case JobStatus.succeeded || JobStatus.partial:
        final result = job.result;
        if (result == null) {
          _fail(id, ApiFailure.invalidResponse().safeMessage, null);
          return;
        }
        _update(
          id,
          (e) => e.copyWith(
            status: ChatEntryStatus.done,
            replyText: result.text,
            sourceStatus: result.sourceStatus,
            partial: job.status == JobStatus.partial,
          ),
        );
      case JobStatus.awaitingConfirmation:
        _fail(
          id,
          'Pesan butuh konfirmasi. Konfirmasi belum tersedia di aplikasi; '
          'lanjutkan lewat Telegram.',
          null,
        );
      case JobStatus.failed || JobStatus.cancelled:
        final err = job.error;
        _fail(
          id,
          err?.safeMessage ??
              (job.status == JobStatus.cancelled
                  ? 'Pesan dibatalkan.'
                  : 'HYERA gagal memproses pesan.'),
          err?.correlationId,
        );
      case JobStatus.unknown ||
          JobStatus.queued ||
          JobStatus.running ||
          JobStatus.cancelRequested:
        _fail(id, 'Status pesan tidak dikenali aplikasi.', null);
    }
  }

  void _fail(
    String id,
    String message,
    String? correlationId, {
    bool canResend = false,
  }) => _update(
    id,
    (e) => e.copyWith(
      status: ChatEntryStatus.error,
      errorMessage: message,
      correlationId: correlationId,
      canResend: canResend,
    ),
  );

  static ChatEntryStatus _statusOf(JobStatus s) => switch (s) {
    JobStatus.queued => ChatEntryStatus.queued,
    _ => ChatEntryStatus.running,
  };

  ChatEntry? _find(String id) {
    for (final e in state) {
      if (e.clientMessageId == id) return e;
    }
    return null;
  }

  void _update(String id, ChatEntry Function(ChatEntry) change) {
    state = [
      for (final e in state)
        if (e.clientMessageId == id) change(e) else e,
    ];
  }
}

final chatControllerProvider =
    NotifierProvider<ChatController, List<ChatEntry>>(ChatController.new);
