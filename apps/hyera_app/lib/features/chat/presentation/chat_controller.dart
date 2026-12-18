import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/ids.dart';
import '../../../core/backend/models.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/session/session_controller.dart';
import '../attachments/attachment_models.dart';
import '../attachments/attachment_tray.dart';
import '../domain/chat_entry.dart';
import '../voice/voice_controller.dart';
import 'chat_draft.dart';

/// Kebijakan polling job (bisa di-override di test).
///
/// Jeda mengikuti `retry_after_ms` server (dibatasi [maxDelay]); polling
/// berhenti bila total jeda mencapai [maxTotalWait] (±200 dtk, gateway-v0.2
/// §4.7) atau [maxAttempts] terlewati.
class PollPolicy {
  const PollPolicy({
    this.initialDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 5),
    this.maxAttempts = 120,
    this.maxTotalWait = const Duration(seconds: 200),
    this.maxTotalWaitWithAttachments = const Duration(seconds: 420),
  });

  final Duration initialDelay;
  final Duration maxDelay;
  final int maxAttempts;
  final Duration maxTotalWait;

  /// Job berlampiran boleh berjalan sampai 420 dtk di server
  /// (gateway-v0.3 R6); polling mengikutinya.
  final Duration maxTotalWaitWithAttachments;

  /// Jeda sebelum percobaan ke-[attempt] (mulai 0): hormati
  /// `retry_after_ms` dari server, selain itu backoff eksponensial.
  Duration delayFor(int attempt, int? retryAfterMs) {
    if (retryAfterMs != null && retryAfterMs >= 0) {
      return Duration(milliseconds: min(retryAfterMs, maxDelay.inMilliseconds));
    }
    final ms = initialDelay.inMilliseconds * pow(2, min(attempt, 20));
    return Duration(milliseconds: min(ms.toInt(), maxDelay.inMilliseconds));
  }
}

final pollPolicyProvider = Provider<PollPolicy>((ref) => const PollPolicy());

/// Pembuat ID pesan client (bisa di-override di test).
final clientMessageIdFactoryProvider = Provider<String Function()>(
  (ref) => newClientMessageId,
);

/// Jam untuk kedaluwarsa konfirmasi (bisa di-override di test).
final chatClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Hasil percobaan kirim dari UI.
enum SendResult { sent, empty, tooLong, busy, expired }

/// Pesan untuk lampiran yang tidak bisa dipakai lagi (`410`, salinan lokal
/// hilang). Teks tidak diterjemahkan dari server agar sama dengan desain D8.
const attachmentGoneMessage = 'Lampiran sudah tidak ada. Pilih lagi.';

const maxMessageLength = 4000;
const historyPageSize = 30;
const unknownStatusMessage =
    'Status belum diketahui. Buka riwayat untuk memeriksa; jangan kirim ulang.';

class ChatMetaController extends Notifier<ChatMeta> {
  @override
  ChatMeta build() => const ChatMeta();

  void update(ChatMeta Function(ChatMeta) change) => state = change(state);

  void reset() => state = const ChatMeta();
}

final chatMetaProvider = NotifierProvider<ChatMetaController, ChatMeta>(
  ChatMetaController.new,
);

/// Ada pesan yang masih dikirim/antre/berjalan → composer terkunci.
final chatBusyProvider = Provider<bool>(
  (ref) => ref.watch(chatControllerProvider).any((e) => e.isActive),
);

/// State percakapan in-memory (tanpa cache lokal, ADR-APP-005). Riwayat
/// selalu dari server.
class ChatController extends Notifier<List<ChatEntry>> {
  /// Pesan riwayat mentah yang sudah dimuat, terbaru dulu.
  List<HistoryMessage> _raw = [];
  String? _cursor;
  final Set<String> _polling = {};

  /// Unggahan yang sedang berjalan, per `clientMessageId` (untuk Batal).
  final Map<String, UploadCancelToken> _uploads = {};
  bool _historyBusy = false;

  @override
  List<ChatEntry> build() {
    // Percakapan in-memory dikosongkan saat sesi berakhir
    // (logout / sesi dicabut).
    ref.listen(sessionProvider.select((s) => s.status), (_, next) {
      if (next == SessionStatus.signedOut) {
        _raw = [];
        _cursor = null;
        _polling.clear();
        for (final t in _uploads.values) {
          t.cancel();
        }
        _uploads.clear();
        // Salinan lokal lampiran tidak boleh tertinggal sesudah Keluar (L6).
        unawaited(_deleteLocalCopies(state));
        state = const [];
        ref.read(chatMetaProvider.notifier).reset();
      }
    });
    return const [];
  }

  // ---- Kirim ----

  /// Kirim pesan baru dengan `client_message_id` baru. Satu pesan aktif:
  /// ditolak (`busy`) bila ada pesan yang belum selesai.
  ///
  /// [replyToMessageId] (D6): `assistant_message_id` pesan HYERA yang
  /// dibalas. `text` tetap teks pengguna saja; arti balasan ditentukan Core.
  ///
  /// [attachments] (D8): berkas dari baki. Pesan boleh tanpa teks bila ada
  /// lampiran. Kepemilikan salinan lokal pindah ke pesan ini.
  Future<SendResult> send(
    String text, {
    String? replyToMessageId,
    List<PickedAttachment> attachments = const [],
  }) => _sendNew(
    text,
    replyToMessageId: replyToMessageId,
    attachments: attachments,
  );

  /// "Kirim tanpa kutipan" (D2 baris `404`, F-APP-23): pesan yang ditolak
  /// karena pesan yang dibalas tidak ditemukan diganti **pesan baru** (key
  /// baru) tanpa `reply_to_message_id`. Key pesan gagal tidak pernah dipakai
  /// ulang. Pesan pertama tidak pernah diterima server (`404` sebelum `202`).
  Future<SendResult> sendWithoutQuote(String clientMessageId) async {
    final entry = _find(clientMessageId);
    if (entry == null || !entry.isReplyTargetMissing) return SendResult.empty;
    if (state.any((e) => e.isActive)) return SendResult.busy;
    state = [
      for (final e in state)
        if (e.clientMessageId != clientMessageId) e,
    ];
    return _sendNew(entry.text);
  }

  Future<SendResult> _sendNew(
    String text, {
    String? replyToMessageId,
    String? answerOf,
    List<PickedAttachment> attachments = const [],
  }) async {
    final trimmed = text.trim();
    final early = trimmed.isEmpty && attachments.isEmpty
        ? SendResult.empty
        : trimmed.length > maxMessageLength
        ? SendResult.tooLong
        : state.any((e) => e.isActive)
        ? SendResult.busy
        : null;
    if (early != null) {
      // Tidak terkirim: salinan lokal yang sudah diserahkan tidak boleh
      // tertinggal di cache.
      final store = ref.read(attachmentStoreProvider);
      for (final a in attachments) {
        unawaited(store.delete(a.path));
      }
      return early;
    }
    final id = ref.read(clientMessageIdFactoryProvider)();
    state = [
      ...state,
      ChatEntry(
        clientMessageId: id,
        text: trimmed,
        status: ChatEntryStatus.sending,
        replyToMessageId: replyToMessageId,
        answerOf: answerOf,
        createdAt: ref.read(chatClockProvider)(),
        // Key unggah dibuat sekali per giliran dan dipakai ulang saat Kirim
        // ulang; memilih ulang berkas selalu menghasilkan key baru (R15).
        attachments: [
          for (final a in attachments)
            ChatAttachment.fromPicked(a, newUploadKey()),
        ],
      ),
    ];
    await _submit(id);
    return SendResult.sent;
  }

  /// Kirim ulang pesan yang gagal **sebelum** `202`, dengan key **sama**,
  /// sehingga server (bila sudah menerima) tidak menggandakan pesan.
  Future<void> resend(String clientMessageId) async {
    final entry = _find(clientMessageId);
    if (entry == null || !entry.canResend) return;
    if (state.any((e) => e.isActive)) return;
    // `429`: hormati `Retry-After` server (tombol juga nonaktif di UI).
    final after = entry.resendAfter;
    if (after != null && ref.read(chatClockProvider)().isBefore(after)) {
      return;
    }
    _update(
      clientMessageId,
      (e) => e.copyWith(status: ChatEntryStatus.sending, clearError: true),
    );
    await _submit(clientMessageId);
  }

  Future<void> _submit(String id) async {
    var entry = _find(id);
    if (entry == null) return;
    final repo = ref.read(hyeraRepositoryProvider);
    if (entry.hasAttachments) {
      if (!await _uploadAll(id)) return;
      entry = _find(id);
      if (entry == null) return;
    }
    final JobAccepted accepted;
    try {
      accepted = await repo.submitMessage(
        SubmitMessageRequest(
          clientMessageId: id,
          text: entry.text,
          replyToMessageId: entry.replyToMessageId,
          attachmentIds: [for (final a in entry.attachments) ?a.uploadId],
          voice:
              entry.attachments.length == 1 && entry.attachments.first.isVoice,
        ),
      );
    } on ApiFailure catch (f) {
      if (!ref.mounted) return;
      _noteFailure(f);
      final retryAfter = f.retryAfter;
      final gone =
          f.code == ApiErrorCode.uploadExpired ||
          f.code == ApiErrorCode.uploadAttached;
      if (gone) unawaited(_deleteLocalCopies([entry]));
      _fail(
        id,
        gone ? attachmentGoneMessage : f.safeMessage,
        f.correlationId,
        canResend: f.retryable,
        errorCode: f.code,
        resendAfter: retryAfter == null
            ? null
            : ref.read(chatClockProvider)().add(retryAfter),
      );
      // Jawaban konfirmasi yang pasti tidak terkirim: kartu bisa dijawab lagi.
      final src = entry.answerOf;
      if (src != null && !f.retryable) {
        _update(src, (e) => e.copyWith(clearConfirmationAnswer: true));
      }
      return;
    }
    if (!ref.mounted) return;
    // Sesudah `202` salinan lokal tidak diperlukan lagi (D8, L6).
    final copies = _find(id);
    if (copies != null) unawaited(_deleteLocalCopies([copies]));
    _update(
      id,
      (e) => e.copyWith(
        status: _statusOf(accepted.status),
        jobId: accepted.jobId,
        messageId: accepted.messageId,
        clearUpload: true,
        attachments: [
          for (final a in e.attachments) a.copyWith(clearLocalPath: true),
        ],
      ),
    );
    await _poll(id, accepted.jobId);
  }

  // ---- Unggah lampiran (D8) ----

  /// Mengunggah lampiran yang belum punya `upload_id`, berurutan, dengan
  /// progres byte nyata. `true` bila semua titipan siap. Kegagalan jaringan
  /// bisa dikirim ulang dengan key yang sama; penolakan server tidak.
  Future<bool> _uploadAll(String id) async {
    final repo = ref.read(hyeraRepositoryProvider);
    final cancel = UploadCancelToken();
    _uploads[id] = cancel;
    try {
      final start = _find(id);
      if (start == null) return false;
      final count = start.attachments.length;
      for (var i = 0; i < count; i++) {
        final current = _find(id);
        if (current == null) return false;
        final a = current.attachments[i];
        if (a.uploadId != null) continue;
        final path = a.localPath;
        if (path == null || !File(path).existsSync()) {
          _fail(
            id,
            attachmentGoneMessage,
            null,
            errorCode: ApiErrorCode.uploadExpired,
          );
          _update(id, (e) => e.copyWith(clearUpload: true));
          return false;
        }
        _update(
          id,
          (e) => e.copyWith(
            upload: UploadProgress(
              index: i,
              count: count,
              sent: 0,
              total: a.size,
            ),
          ),
        );
        final UploadedFile uploaded;
        var lastPercent = -1;
        try {
          uploaded = await repo.uploadFile(
            idempotencyKey: a.uploadKey!,
            source: UploadSource(
              name: a.name,
              mime: a.mime,
              size: a.size,
              durationMs: a.durationMs,
              open: () => File(path).openRead(),
            ),
            cancel: cancel,
            onProgress: (sent, total) {
              if (!ref.mounted) return;
              // Satu pembaruan state per persen, bukan per potongan byte.
              final percent = total <= 0 ? 0 : sent * 100 ~/ total;
              if (percent == lastPercent && sent < total) return;
              lastPercent = percent;
              _update(
                id,
                (e) => e.upload == null
                    ? e
                    : e.copyWith(
                        upload: e.upload!.copyWith(sent: sent, total: total),
                      ),
              );
            },
          );
        } on ApiFailure catch (f) {
          if (!ref.mounted) return false;
          if (cancel.isCancelled) return false; // ditangani cancelUpload
          _noteFailure(f);
          final retryAfter = f.retryAfter;
          _fail(
            id,
            f.safeMessage,
            f.correlationId,
            canResend: f.retryable,
            errorCode: f.code,
            resendAfter: retryAfter == null
                ? null
                : ref.read(chatClockProvider)().add(retryAfter),
          );
          _update(id, (e) => e.copyWith(clearUpload: true));
          return false;
        }
        if (!ref.mounted) return false;
        _update(
          id,
          (e) => e.copyWith(
            attachments: [
              for (var j = 0; j < e.attachments.length; j++)
                if (j == i)
                  e.attachments[j].copyWith(uploadId: uploaded.uploadId)
                else
                  e.attachments[j],
            ],
          ),
        );
      }
      _update(id, (e) => e.copyWith(clearUpload: true));
      return true;
    } finally {
      _uploads.remove(id);
    }
  }

  /// Batal saat mengunggah (D8): tidak terkirim, teks dan lampiran kembali ke
  /// kotak tulis, titipan yang sudah sampai dibuang (`DELETE /uploads/{id}`).
  Future<void> cancelUpload(String clientMessageId) async {
    final entry = _find(clientMessageId);
    if (entry == null || !entry.canCancelUpload) return;
    _uploads[clientMessageId]?.cancel();
    await _returnToComposer(entry, keepFiles: true);
  }

  /// "Kembalikan ke kotak tulis" untuk pesan berlampiran yang ditolak server
  /// atau gagal: teks kembali; lampiran kembali bila salinannya masih ada
  /// (kecuali `410`, yang meminta owner memilih lagi). Key unggah baru dibuat
  /// saat dikirim berikutnya (R15).
  Future<void> returnToComposer(String clientMessageId) async {
    final entry = _find(clientMessageId);
    if (entry == null || entry.isActive || entry.jobId != null) return;
    await _returnToComposer(
      entry,
      keepFiles:
          entry.errorCode != ApiErrorCode.uploadExpired &&
          entry.errorCode != ApiErrorCode.uploadAttached,
    );
  }

  Future<void> _returnToComposer(
    ChatEntry entry, {
    required bool keepFiles,
  }) async {
    final repo = ref.read(hyeraRepositoryProvider);
    final id = entry.clientMessageId;
    state = [
      for (final e in state)
        if (e.clientMessageId != id) e,
    ];
    // Teks kembali; draf yang sudah diketik sesudahnya tidak ditimpa.
    final draft = ref.read(chatDraftProvider);
    if (entry.text.isNotEmpty) {
      draft.text = draft.text.trim().isEmpty
          ? entry.text
          : '${entry.text}\n${draft.text}';
    }
    final store = ref.read(attachmentStoreProvider);
    final restored = <PickedAttachment>[];
    for (final a in entry.attachments) {
      final path = a.localPath;
      if (keepFiles && path != null && File(path).existsSync()) {
        restored.add(
          PickedAttachment(
            id: '${a.uploadKey ?? a.name}-r',
            name: a.name,
            mime: a.mime,
            size: a.size,
            kind: a.kind,
            path: path,
            durationMs: a.durationMs,
            isVoice: a.isVoice,
          ),
        );
      } else if (path != null) {
        await store.delete(path);
      }
    }
    // Rekaman mic kembali ke Dengar ulang, bukan ke baki lampiran (D9).
    final voice = restored.where((r) => r.isVoice).toList();
    final files = restored.where((r) => !r.isVoice).toList();
    for (final v in voice) {
      await ref.read(voiceControllerProvider.notifier).restore(v);
    }
    if (files.isNotEmpty) {
      await ref.read(attachmentTrayProvider.notifier).restore(files);
    }
    // Titipan yang sudah sampai dibuang; kegagalan hanya berarti penyapu
    // server (≤ 24 jam) yang membersihkannya.
    for (final a in entry.attachments) {
      final uploadId = a.uploadId;
      if (uploadId == null) continue;
      try {
        await repo.deleteUpload(uploadId);
      } on ApiFailure catch (f) {
        if (f.code == ApiErrorCode.uploadAttached && ref.mounted) {
          // Sudah terikat ke pesan: riwayat server yang benar.
          unawaited(loadHistory());
        }
      }
    }
  }

  Future<void> _deleteLocalCopies(Iterable<ChatEntry> entries) async {
    final store = ref.read(attachmentStoreProvider);
    for (final e in entries) {
      for (final a in e.attachments) {
        final path = a.localPath;
        if (path != null) await store.delete(path);
      }
    }
  }

  // ---- Polling ----

  Future<void> _poll(String id, String jobId, {bool immediate = false}) async {
    if (!_polling.add(jobId)) return;
    try {
      final repo = ref.read(hyeraRepositoryProvider);
      final policy = ref.read(pollPolicyProvider);
      int? retryAfterMs;
      var waited = Duration.zero;
      // Job berlampiran: batas 420 dtk (R6), bukan ±200 dtk.
      final maxWait = (_find(id)?.hasAttachments ?? false)
          ? policy.maxTotalWaitWithAttachments
          : policy.maxTotalWait;
      for (var attempt = 0; attempt < policy.maxAttempts; attempt++) {
        if (!(immediate && attempt == 0)) {
          final delay = policy.delayFor(attempt, retryAfterMs);
          if (waited + delay > maxWait) break;
          waited += delay;
          await Future<void>.delayed(delay);
        }
        if (!ref.mounted || _find(id) == null) return;
        final Job job;
        try {
          job = await repo.getJob(jobId);
        } on ApiFailure catch (f) {
          if (!ref.mounted) return;
          _noteFailure(f);
          // Pesan sudah diterima server; jangan sarankan kirim ulang buta.
          _fail(id, f.safeMessage, f.correlationId, canResend: false);
          return;
        }
        if (!ref.mounted || _find(id) == null) return;
        retryAfterMs = job.retryAfterMs;
        if (!job.status.stopsPolling) {
          _update(id, (e) {
            // Setelah Hentikan, tampilan tetap berjalan sampai server final.
            return e.copyWith(status: _statusOf(job.status));
          });
          continue;
        }
        _finish(id, job);
        return;
      }
      if (!ref.mounted) return;
      _update(
        id,
        (e) => e.copyWith(
          status: ChatEntryStatus.unknown,
          errorMessage: unknownStatusMessage,
        ),
      );
    } finally {
      _polling.remove(jobId);
    }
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
            replyAt: ref.read(chatClockProvider)(),
            assistantMessageId: result.assistantMessageId,
            sourceStatus: result.sourceStatus,
            partial: job.status == JobStatus.partial,
          ),
        );
      case JobStatus.awaitingConfirmation:
        final result = job.result;
        final confirmation = job.confirmation;
        if (result == null || confirmation == null) {
          _fail(id, ApiFailure.invalidResponse().safeMessage, null);
          return;
        }
        _update(
          id,
          (e) => e.copyWith(
            status: ChatEntryStatus.done,
            replyText: result.text,
            replyAt: ref.read(chatClockProvider)(),
            assistantMessageId: result.assistantMessageId,
            sourceStatus: result.sourceStatus,
            confirmation: confirmation,
          ),
        );
      case JobStatus.failed || JobStatus.cancelled:
        final err = job.error;
        final cancelled = job.status == JobStatus.cancelled;
        _update(
          id,
          (e) => e.copyWith(
            status: cancelled
                ? ChatEntryStatus.cancelled
                : ChatEntryStatus.error,
            errorMessage:
                err?.safeMessage ??
                (cancelled
                    ? 'Pesan dibatalkan.'
                    : 'HYERA gagal memproses pesan.'),
            correlationId: err?.correlationId,
            outcomeUnknown: job.outcomeUnknown,
            canResend: false,
            // Hanya `failed` yang memastikan hasil tidak terjadi (R2).
            processFailed: !cancelled,
          ),
        );
      case JobStatus.unknown:
        _update(
          id,
          (e) => e.copyWith(
            status: ChatEntryStatus.unknown,
            errorMessage: unknownStatusMessage,
            outcomeUnknown: job.outcomeUnknown,
          ),
        );
      case JobStatus.queued || JobStatus.running || JobStatus.cancelRequested:
        _fail(id, 'Status pesan tidak dikenali aplikasi.', null);
    }
  }

  // ---- Cancel dan konfirmasi ----

  /// Menghentikan **penantian**. Aksi yang sudah berjalan di Core mungkin
  /// tetap terjadi (§4.3); hasil akhirnya tetap dari server.
  Future<void> cancel(String clientMessageId) async {
    final entry = _find(clientMessageId);
    if (entry == null || !entry.canCancel) return;
    _update(
      clientMessageId,
      (e) => e.copyWith(cancelRequested: true, clearNotice: true),
    );
    try {
      final r = await ref.read(hyeraRepositoryProvider).cancelJob(entry.jobId!);
      if (!ref.mounted) return;
      if (r.status == JobStatus.cancelled) {
        _update(
          clientMessageId,
          (e) => e.isActive
              ? e.copyWith(
                  status: ChatEntryStatus.cancelled,
                  errorMessage: 'Pesan dibatalkan.',
                )
              : e,
        );
      }
      // cancel_requested / status final lain: polling yang berjalan
      // melanjutkan sampai server memberi status akhir.
    } on ApiFailure catch (f) {
      if (!ref.mounted) return;
      _noteFailure(f);
      _update(
        clientMessageId,
        (e) => e.copyWith(
          cancelRequested: false,
          notice: 'Gagal menghentikan: ${f.safeMessage}',
        ),
      );
    }
  }

  /// Tombol Ya/Batal: hanya mengirim pesan biasa (`"ya"`/`"batal"`) dengan
  /// `reply_to_message_id` = pesan asisten pratinjau. Hasilnya adalah
  /// jawaban PA di job berikutnya; App tidak menebaknya.
  Future<SendResult> answerConfirmation(
    String clientMessageId,
    ConfirmationAnswer answer,
  ) async {
    final entry = _find(clientMessageId);
    if (entry == null) return SendResult.empty;
    if (entry.confirmation != null &&
        entry.confirmation!.isExpiredAt(ref.read(chatClockProvider)())) {
      return SendResult.expired;
    }
    if (!entry.canAnswerConfirmation(ref.read(chatClockProvider)())) {
      return SendResult.empty;
    }
    if (state.any((e) => e.isActive)) return SendResult.busy;
    _update(clientMessageId, (e) => e.copyWith(confirmationAnswer: answer));
    final result = await _sendNew(
      answer == ConfirmationAnswer.yes ? 'ya' : 'batal',
      replyToMessageId: entry.assistantMessageId,
      answerOf: clientMessageId,
    );
    if (result != SendResult.sent) {
      _update(
        clientMessageId,
        (e) => e.copyWith(clearConfirmationAnswer: true),
      );
    }
    return result;
  }

  // ---- Riwayat ----

  /// Memuat 30 pesan terakhir (saat layar dibuka / app kembali ke depan),
  /// menggabungkannya dengan state lokal, dan merekonsiliasi job yang belum
  /// selesai lewat `GET /jobs/{id}` tanpa kirim ulang.
  Future<void> loadHistory() async {
    if (_historyBusy) return;
    _historyBusy = true;
    final meta = ref.read(chatMetaProvider.notifier);
    meta.update(
      (m) => m.copyWith(loadingHistory: true, clearHistoryError: true),
    );
    final MessagePage page;
    try {
      page = await ref
          .read(hyeraRepositoryProvider)
          .listMessages(limit: historyPageSize);
    } on ApiFailure catch (f) {
      _historyBusy = false;
      if (!ref.mounted) return;
      _noteFailure(f);
      meta.update(
        (m) => m.copyWith(loadingHistory: false, historyError: f.safeMessage),
      );
      return;
    }
    _historyBusy = false;
    if (!ref.mounted) return;
    final known = _raw.map((m) => m.messageId).toSet();
    final fresh = page.items.where((m) => !known.contains(m.messageId));
    final firstLoad = _raw.isEmpty;
    _raw = [...fresh, ..._raw];
    if (firstLoad) _cursor = page.nextCursor;
    _rebuild();
    meta.update(
      (m) => m.copyWith(
        loadingHistory: false,
        historyLoaded: true,
        hasOlder: _cursor != null,
      ),
    );
    await _reconcile();
  }

  /// Memuat pesan yang lebih lama (menggulir ke atas).
  Future<void> loadOlder() async {
    final cursor = _cursor;
    final meta = ref.read(chatMetaProvider.notifier);
    if (cursor == null ||
        _historyBusy ||
        ref.read(chatMetaProvider).loadingOlder) {
      return;
    }
    _historyBusy = true;
    meta.update((m) => m.copyWith(loadingOlder: true, clearHistoryError: true));
    final MessagePage page;
    try {
      page = await ref
          .read(hyeraRepositoryProvider)
          .listMessages(limit: historyPageSize, before: cursor);
    } on ApiFailure catch (f) {
      _historyBusy = false;
      if (!ref.mounted) return;
      _noteFailure(f);
      meta.update(
        (m) => m.copyWith(loadingOlder: false, historyError: f.safeMessage),
      );
      return;
    }
    _historyBusy = false;
    if (!ref.mounted) return;
    final known = _raw.map((m) => m.messageId).toSet();
    _raw = [..._raw, ...page.items.where((m) => !known.contains(m.messageId))];
    _cursor = page.nextCursor;
    _rebuild();
    meta.update(
      (m) => m.copyWith(loadingOlder: false, hasOlder: _cursor != null),
    );
  }

  /// Job riwayat yang belum selesai (maks 2 terbaru, sesuai batas server)
  /// dipoll tanpa mengirim ulang pesan.
  Future<void> _reconcile() async {
    final pending = state
        .where(
          (e) =>
              e.fromHistory &&
              e.status == ChatEntryStatus.running &&
              e.jobId != null,
        )
        .toList();
    final recent = pending.length > 2
        ? pending.sublist(pending.length - 2)
        : pending;
    await Future.wait([
      for (final e in recent)
        _poll(e.clientMessageId, e.jobId!, immediate: true),
    ]);
  }

  /// Jendela waktu untuk mengenali pesan yang ack-nya hilang di riwayat
  /// (F-APP-15). Longgar terhadap selisih jam HP–server.
  static const _ackLostBefore = Duration(minutes: 2);
  static const _ackLostAfter = Duration(minutes: 10);

  void _rebuild() {
    final fromServer = _entriesFromHistory(_raw);
    final local = state;
    // Pencocokan 1: lewat ID server (message_id / job_id).
    final match = <String, ChatEntry>{};
    for (final h in fromServer) {
      final l = local
          .where(
            (e) =>
                (e.messageId != null && e.messageId == h.messageId) ||
                (e.jobId != null && e.jobId == h.jobId),
          )
          .firstOrNull;
      if (l != null) match[h.clientMessageId] = l;
    }
    // Pencocokan 2 (F-APP-15): pesan lokal yang gagal sebelum `202` (ack
    // hilang) bisa saja sudah tersimpan di server. Riwayat tidak memuat
    // `client_message_id`, jadi dicocokkan satu-satu lewat teks yang sama
    // persis dan waktu yang berdekatan. Entri lokal lalu mengambil data
    // server (sama seperti respons replay) sehingga tidak tampil ganda dan
    // tidak ditawari kirim ulang lagi.
    final matchedLocal = match.values.map((e) => e.clientMessageId).toSet();
    for (final l in local) {
      if (matchedLocal.contains(l.clientMessageId) ||
          l.fromHistory ||
          l.status != ChatEntryStatus.error ||
          !l.canResend ||
          l.messageId != null ||
          l.jobId != null ||
          l.createdAt == null) {
        continue;
      }
      final h = fromServer
          .where(
            (h) =>
                !match.containsKey(h.clientMessageId) &&
                h.messageId != null &&
                h.text == l.text &&
                h.attachments.length == l.attachments.length &&
                h.createdAt != null &&
                !h.createdAt!.isBefore(l.createdAt!.subtract(_ackLostBefore)) &&
                !h.createdAt!.isAfter(l.createdAt!.add(_ackLostAfter)),
          )
          .firstOrNull;
      if (h == null) continue;
      match[h.clientMessageId] = l;
      matchedLocal.add(l.clientMessageId);
    }

    final used = <String>{};
    final merged = <ChatEntry>[];
    for (final h in fromServer) {
      final l = match[h.clientMessageId];
      if (l == null) {
        merged.add(h);
        continue;
      }
      used.add(l.clientMessageId);
      final adopted = l.messageId == null && l.jobId == null;
      final lateReply =
          h.replyText != null &&
          (l.status == ChatEntryStatus.unknown ||
              l.status == ChatEntryStatus.cancelled ||
              (l.status == ChatEntryStatus.error && l.jobId != null));
      if (l.isActive) {
        merged.add(l);
      } else if (adopted || lateReply) {
        merged.add(h.copyWith(clientMessageId: l.clientMessageId));
      } else {
        merged.add(
          l.confirmationAnswer == null && h.confirmationAnswer != null
              ? l.copyWith(confirmationAnswer: h.confirmationAnswer)
              : l,
        );
      }
    }
    // Entri lokal yang belum ada di server (belum `202`/gagal) tetap di akhir.
    merged.addAll(
      local.where((e) => !used.contains(e.clientMessageId) && !e.fromHistory),
    );
    state = merged;
  }

  /// Pesan riwayat (terbaru dulu) → giliran kronologis.
  List<ChatEntry> _entriesFromHistory(List<HistoryMessage> newestFirst) {
    final entries = <ChatEntry>[];
    for (final m in newestFirst.reversed) {
      if (m.role == MessageRole.user) {
        // R5: label pengganti hanya cadangan; lampiran tampil dari metadata,
        // jadi label itu tidak ditampilkan dobel.
        final hasLabel =
            m.attachments.isNotEmpty &&
            m.text == attachmentFallbackLabel(m.attachments);
        entries.add(
          ChatEntry(
            clientMessageId: 'srv-${m.messageId}',
            text: hasLabel ? '' : m.text,
            attachments: [
              for (final a in m.attachments) ChatAttachment.fromServer(a),
            ],
            // Belum ada jawaban: job dianggap berjalan sampai direkonsiliasi.
            status: m.jobId == null
                ? ChatEntryStatus.done
                : ChatEntryStatus.running,
            messageId: m.messageId,
            jobId: m.jobId,
            replyToMessageId: m.replyToMessageId,
            createdAt: m.createdAt,
            fromHistory: true,
          ),
        );
        continue;
      }
      var i = -1;
      if (m.jobId != null) {
        i = entries.lastIndexWhere(
          (e) => e.jobId == m.jobId && e.assistantMessageId == null,
        );
      } else if (entries.isNotEmpty &&
          entries.last.assistantMessageId == null) {
        i = entries.length - 1;
      }
      if (i >= 0) {
        entries[i] = entries[i].copyWith(
          status: ChatEntryStatus.done,
          replyText: m.text,
          replyAt: m.createdAt,
          assistantMessageId: m.messageId,
          confirmation: m.confirmation,
        );
      } else {
        entries.add(
          ChatEntry(
            clientMessageId: 'srv-${m.messageId}',
            text: '',
            status: ChatEntryStatus.done,
            jobId: m.jobId,
            replyText: m.text,
            replyAt: m.createdAt,
            assistantMessageId: m.messageId,
            confirmation: m.confirmation,
            createdAt: m.createdAt,
            fromHistory: true,
          ),
        );
      }
    }
    // Kartu yang sudah dijawab (dari perangkat ini atau lain).
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      if (e.confirmation == null || e.assistantMessageId == null) continue;
      final answer = entries
          .where((x) => x.replyToMessageId == e.assistantMessageId)
          .firstOrNull;
      if (answer != null) {
        entries[i] = e.copyWith(
          confirmationAnswer: answer.text.trim().toLowerCase() == 'ya'
              ? ConfirmationAnswer.yes
              : ConfirmationAnswer.no,
        );
      }
    }
    return entries;
  }

  // ---- Helper ----

  void _noteFailure(ApiFailure f) {
    if (f.code == ApiErrorCode.chatUnavailable) {
      ref
          .read(chatMetaProvider.notifier)
          .update((m) => m.copyWith(chatUnavailable: true));
    }
  }

  void _fail(
    String id,
    String message,
    String? correlationId, {
    bool canResend = false,
    String? errorCode,
    DateTime? resendAfter,
  }) => _update(
    id,
    (e) => e.copyWith(
      status: ChatEntryStatus.error,
      errorMessage: message,
      correlationId: correlationId,
      canResend: canResend,
      errorCode: errorCode,
      resendAfter: resendAfter,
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

/// Pesan HYERA yang sedang disiapkan untuk dibalas (D6). [excerpt] diambil
/// saat "Balas" dipilih sehingga bar tetap utuh walau daftar berubah.
class ReplyTarget {
  const ReplyTarget({required this.assistantMessageId, required this.excerpt});

  final String assistantMessageId;
  final String excerpt;
}

/// Target balasan di memori (bukan di widget) agar bertahan saat pindah ke
/// Beranda dan kembali (R8). Dikosongkan saat sesi berakhir.
class ReplyTargetController extends Notifier<ReplyTarget?> {
  @override
  ReplyTarget? build() {
    ref.listen(sessionProvider.select((s) => s.status), (_, next) {
      if (next == SessionStatus.signedOut) state = null;
    });
    return null;
  }

  void set(ReplyTarget target) => state = target;

  void clear() => state = null;
}

final chatReplyTargetProvider =
    NotifierProvider<ReplyTargetController, ReplyTarget?>(
      ReplyTargetController.new,
    );

/// D7: pesan yang daftar sumbernya sudah diperluas ("+N lainnya"). Hanya di
/// memori; dikosongkan saat sesi berakhir.
class ExpandedSourcesController extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.listen(sessionProvider.select((s) => s.status), (_, next) {
      if (next == SessionStatus.signedOut) state = const {};
    });
    return const {};
  }

  void expand(String messageId) => state = {...state, messageId};
}

final expandedSourcesProvider =
    NotifierProvider<ExpandedSourcesController, Set<String>>(
      ExpandedSourcesController.new,
    );
