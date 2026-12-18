import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart'
    show CustomSemanticsAction, FocusSemanticEvent;

import '../../../core/api/api_failure.dart';
import '../../../core/backend/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/sanctuary_theme.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../../core/widgets/hyera_persona.dart';
import '../domain/chat_entry.dart';
import '../domain/source_parser.dart';
import 'chat_links.dart';
import 'chat_time.dart';
import 'reply_widgets.dart';
import 'source_chip_row.dart';

/// Lebar maksimum gelembung user terhadap lebar kolom chat (spesifikasi
/// `ChatMessage`: "user tinted bubble max ~85%").
const userBubbleWidthFactor = 0.85;

/// Label semantik pengirim (urutan baca aksesibel, F-APP-18).
const userMessageSemantics = 'Pesan kamu';
const assistantMessageSemantics = 'Balasan HYERA';

/// Nama pengirim yang tampil di atas jawaban asisten (F-APP-18).
const assistantSenderLabel = 'HYERA';

/// Pesan user (bubble tinted, rata kanan, sudut kanan-bawah lebih kecil
/// sebagai "ekor"). Salin/pilih teks lewat menu tahan pesan (D3, R3). URL
/// tampil sebagai teks biasa (tidak ada tautan aktif).
///
/// [failed] (`FailedUserBubble`, D1/D2): tepi 1,5 dp `error` menggantikan tepi
/// `primary`; isi tetap utuh (tidak dicoret, tidak transparan).
class UserBubble extends StatelessWidget {
  const UserBubble({
    super.key,
    required this.text,
    this.failed = false,
    this.semanticsActions,
    this.quote,
    this.attachments,
    this.time,
    this.status,
  });

  final String text;
  final bool failed;

  /// W1: jam kecil di pojok kanan bawah (waktu lokal HP). `null` = tanpa jam
  /// (pesan yang masih `sending`).
  final DateTime? time;

  /// W1: ikon status D1 berdampingan dengan jam. Teks status tetap di bawah
  /// bubble (sumber bagi pembaca layar).
  final MessageDisplayStatus? status;

  /// D8: lampiran di atas teks (thumbnail/ikon, nama, ukuran, progres unggah).
  final Widget? attachments;

  /// D6: `QuotedReply` di atas teks (pesan ini membalas pesan HYERA).
  final Widget? quote;

  /// Aksi kustom pembaca layar (D3 "Salin teks").
  final Map<CustomSemanticsAction, VoidCallback>? semanticsActions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth * userBubbleWidthFactor
            : 480.0;
        return Semantics(
          container: true,
          label: [
            userMessageSemantics,
            if (time != null) clockSemantics(time!),
            if (status != null) messageStatusLabel(status!),
          ].join(', '),
          customSemanticsActions: semanticsActions,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                // Tepi primary agar gelembung tidak menyatu dengan gradien
                // lavender latar (F-APP-18).
                border: failed
                    ? Border.all(color: scheme.error, width: 1.5)
                    : Border.all(
                        color: scheme.primary.withValues(
                          alpha: SanctuaryEffects.decorativeBorderOpacity,
                        ),
                      ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(SanctuaryRadius.card),
                  topRight: Radius.circular(SanctuaryRadius.card),
                  bottomLeft: Radius.circular(SanctuaryRadius.card),
                  bottomRight: Radius.circular(SanctuaryRadius.small),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: quote == null && attachments == null && time == null
                    ? Text(
                        text,
                        style: TextStyle(color: scheme.onPrimaryContainer),
                      )
                    : IntrinsicWidth(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (quote != null) ...[
                              quote!,
                              if (attachments != null || text.isNotEmpty)
                                const SizedBox(height: AppSpacing.sm),
                            ],
                            if (attachments != null) ...[
                              attachments!,
                              if (text.isNotEmpty)
                                const SizedBox(height: AppSpacing.xs),
                            ],
                            if (text.isNotEmpty)
                              Text(
                                text,
                                style: TextStyle(
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            if (time != null)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.xs,
                                ),
                                child: ExcludeSemantics(
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ClockLabel(
                                          time: time!,
                                          color: scheme.onPrimaryContainer,
                                        ),
                                        if (status != null) ...[
                                          const SizedBox(width: 4),
                                          _StatusGlyph(status: status!),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Jawaban asisten: teks bersih di atas latar (tanpa bubble), rata kiri,
/// dengan avatar dan nama pengirim agar beda sekilas dari pesan user.
class AssistantMessage extends StatelessWidget {
  const AssistantMessage({
    super.key,
    required this.text,
    this.sourceStatus,
    this.partial = false,
    this.sourcesExpanded = false,
    this.onExpandSources,
    this.semanticsActions,
    this.time,
  });

  /// W1: jam jawaban (waktu lokal HP), pojok kanan bawah.
  final DateTime? time;

  /// Teks asli jawaban. Chip D7 hanya presentasi: salin/pilih teks tetap
  /// memakai teks ini.
  final String text;
  final String? sourceStatus;
  final bool partial;
  final bool sourcesExpanded;
  final VoidCallback? onExpandSources;

  /// Aksi kustom pembaca layar (D3 "Salin teks").
  final Map<CustomSemanticsAction, VoidCallback>? semanticsActions;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final parsed = parseSources(text, sourceStatus);
    return Semantics(
      container: true,
      label: time == null
          ? assistantMessageSemantics
          : '$assistantMessageSemantics, ${clockSemantics(time!)}',
      customSemanticsActions: semanticsActions,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const HyeraPersona.chatAvatar(),
            const SizedBox(width: SanctuarySpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Text(
                      assistantSenderLabel,
                      style: textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  LinkifiedText(parsed.body, style: textTheme.bodyLarge),
                  SourceChipRow(
                    sources: parsed.sources,
                    partial: partial || sourceStatus == 'partial',
                    expanded: sourcesExpanded,
                    onExpand: onExpandSources,
                  ),
                  if (time != null)
                    ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: ClockLabel(time: time!),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Copy chat App v0.2 (`localization-copy.json` blok `appV02`, ID).
abstract final class ChatCopy {
  static const statusSending = 'Mengirim…';
  static const statusAccepted = 'Terkirim';
  static const statusRunning = 'Diproses…';
  static const statusStopping = 'Menghentikan…';
  static const statusSendFailed = 'Gagal terkirim';
  static const statusProcessFailed = 'Gagal diproses';
  static const statusUncertain = 'Hasil belum pasti';
  static const statusCancelled = 'Dihentikan';
  static String statusSemantics(String status) => 'Status pesan: $status';
  static const sendFailedExplain =
      'Belum sampai ke HYERA. Kirim ulang aman: HYERA tidak akan '
      'memprosesnya dua kali.';
  static const sendFailedOffline = 'Tidak ada koneksi.';
  static const sendFailedRateLimited =
      'Terlalu banyak pesan dalam waktu singkat.';
  static const resend = 'Kirim ulang';
  static String resendCountdown(int n) => 'Kirim ulang ($n)';
  static const resendWaitActive = 'Tunggu balasan sebelumnya selesai.';
  static const processFailedTitle = 'HYERA gagal memproses pesan';
  static const rewrite = 'Tulis ulang';
  static const rewriteHint =
      'Teks dimasukkan ke kotak tulis. Tekan Kirim bila masih perlu.';
  static const uncertainTitle = 'Hasil belum pasti';
  static const uncertainBody =
      'Permintaan ini mungkin sudah dijalankan. Cek dulu sebelum mengirim '
      'lagi.';
  static const reloadHistory = 'Muat ulang riwayat';
  static const details = 'Detail';
  static const supportCode = 'Kode bantuan';
}

/// Label status D1 untuk [status].
String messageStatusLabel(MessageDisplayStatus status) => switch (status) {
  MessageDisplayStatus.sending => ChatCopy.statusSending,
  MessageDisplayStatus.accepted => ChatCopy.statusAccepted,
  MessageDisplayStatus.running => ChatCopy.statusRunning,
  MessageDisplayStatus.stopping => ChatCopy.statusStopping,
  MessageDisplayStatus.sendFailed => ChatCopy.statusSendFailed,
  MessageDisplayStatus.processFailed => ChatCopy.statusProcessFailed,
  MessageDisplayStatus.uncertain => ChatCopy.statusUncertain,
  MessageDisplayStatus.cancelled => ChatCopy.statusCancelled,
};

/// Status yang diumumkan pembaca layar (sekali saat masuk, bukan tiap poll).
bool _announces(MessageDisplayStatus s) =>
    s == MessageDisplayStatus.sendFailed ||
    s == MessageDisplayStatus.processFailed ||
    s == MessageDisplayStatus.uncertain;

/// Ikon + warna status D1 (dipakai `MessageStatusLine` dan jam bubble W1).
(HyeraIconData, Color) messageStatusIcon(
  BuildContext context,
  MessageDisplayStatus status,
) {
  final scheme = Theme.of(context).colorScheme;
  final sanctuary = SanctuaryTheme.of(context);
  return switch (status) {
    MessageDisplayStatus.sending => (HyeraIcons.clock, scheme.onSurfaceVariant),
    MessageDisplayStatus.accepted => (
      HyeraIcons.check,
      scheme.onSurfaceVariant,
    ),
    MessageDisplayStatus.running ||
    MessageDisplayStatus.stopping => (HyeraIcons.spin, scheme.onSurfaceVariant),
    MessageDisplayStatus.sendFailed ||
    MessageDisplayStatus.processFailed => (HyeraIcons.alert, scheme.error),
    MessageDisplayStatus.uncertain => (HyeraIcons.help, sanctuary.warning),
    MessageDisplayStatus.cancelled => (
      HyeraIcons.stopped,
      scheme.onSurfaceVariant,
    ),
  };
}

/// Ikon status kecil di dalam bubble (dekoratif; label ada di bawah bubble).
class _StatusGlyph extends StatelessWidget {
  const _StatusGlyph({required this.status});

  final MessageDisplayStatus status;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = messageStatusIcon(context, status);
    return HyeraIcon(icon, size: 12, color: color);
  }
}

/// `MessageStatusLine` (D1): ikon 16 + label 12/600 di bawah bubble user.
/// Label selalu warna `text` (aman di atas gradient, VD-B14); warna semantik
/// hanya untuk ikon. Tanpa persentase dan tanpa label "selesai" (R1).
class MessageStatusLine extends StatelessWidget {
  const MessageStatusLine({super.key, required this.status});

  final MessageDisplayStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = messageStatusLabel(status);
    final (icon, iconColor) = messageStatusIcon(context, status);
    return Semantics(
      label: ChatCopy.statusSemantics(label),
      liveRegion: _announces(status),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          HyeraIcon(icon, size: 16, color: iconColor),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris teks status di bawah bubble hanya untuk keadaan yang butuh tindakan
/// atau perhatian (keputusan supervisor 17 Des 2026). Terkirim/diterima
/// normal cukup ikon kecil di samping jam (W1).
bool statusNeedsLine(MessageDisplayStatus status) =>
    status != MessageDisplayStatus.accepted;

/// Teks jujur di samping tombol Hentikan (§4.3).
const cancelHonestyText =
    'Hentikan hanya berhenti menunggu. Aksi yang sudah berjalan mungkin '
    'tetap terjadi.';

/// Kalimat penjelas "Gagal terkirim" (D2).
String sendFailedExplanation(ChatEntry entry) {
  if (entry.isReplyTargetMissing) return ReplyCopy.replyTargetMissing;
  if (!entry.canResend) {
    return entry.errorMessage ?? ChatCopy.statusSendFailed;
  }
  final lead = switch (entry.errorCode) {
    ApiErrorCode.networkUnavailable => '${ChatCopy.sendFailedOffline} ',
    ApiErrorCode.rateLimited => '${ChatCopy.sendFailedRateLimited} ',
    _ => '',
  };
  return '$lead${ChatCopy.sendFailedExplain}';
}

/// `FailedMessageActions` (D2) untuk "Gagal terkirim": penjelas + tombol
/// "Kirim ulang" (key sama). `429` → tombol nonaktif dengan hitung mundur
/// dari `Retry-After`; ada pesan aktif lain → nonaktif + alasan. Tidak
/// `retryable` → hanya `safe_message`, tanpa tombol. Tidak ada kirim ulang
/// otomatis.
class FailedMessageActions extends StatefulWidget {
  const FailedMessageActions({
    super.key,
    required this.entry,
    required this.busy,
    required this.now,
    required this.onResend,
    this.onSendWithoutQuote,
  });

  final ChatEntry entry;

  /// D2 baris `404` (D6): kirim sebagai pesan **baru** tanpa kutipan.
  final VoidCallback? onSendWithoutQuote;

  /// Ada pesan lain yang masih aktif (satu pesan aktif, §4.7).
  final bool busy;
  final DateTime Function() now;
  final VoidCallback onResend;

  @override
  State<FailedMessageActions> createState() => _FailedMessageActionsState();
}

class _FailedMessageActionsState extends State<FailedMessageActions> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(FailedMessageActions old) {
    super.didUpdateWidget(old);
    if (old.entry.resendAfter != widget.entry.resendAfter) _schedule();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  int _remainingSeconds() {
    final after = widget.entry.resendAfter;
    if (after == null) return 0;
    final ms = after.difference(widget.now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  void _schedule() {
    _tick?.cancel();
    if (_remainingSeconds() <= 0) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() {});
      if (_remainingSeconds() <= 0) t.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final scheme = Theme.of(context).colorScheme;
    final body = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(fontSize: 14, color: scheme.onSurface);
    final remaining = _remainingSeconds();
    final enabled = !widget.busy && remaining == 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          sendFailedExplanation(entry),
          textAlign: TextAlign.end,
          style: body,
        ),
        if (entry.isReplyTargetMissing &&
            widget.onSendWithoutQuote != null) ...[
          const SizedBox(height: AppSpacing.xs),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(
                AppSizes.minTouchTarget,
                AppSizes.minTouchTarget,
              ),
              shape: const StadiumBorder(),
            ),
            onPressed: widget.busy ? null : widget.onSendWithoutQuote,
            icon: const HyeraIcon(HyeraIcons.retry),
            label: const Text(ReplyCopy.sendWithoutQuote),
          ),
          if (widget.busy)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                ChatCopy.resendWaitActive,
                textAlign: TextAlign.end,
                style: body,
              ),
            ),
        ],
        if (entry.canResend) ...[
          const SizedBox(height: AppSpacing.xs),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(
                AppSizes.minTouchTarget,
                AppSizes.minTouchTarget,
              ),
              shape: const StadiumBorder(),
            ),
            onPressed: enabled ? widget.onResend : null,
            icon: const HyeraIcon(HyeraIcons.retry),
            label: Text(
              remaining > 0
                  ? ChatCopy.resendCountdown(remaining)
                  : ChatCopy.resend,
            ),
          ),
          if (widget.busy)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                ChatCopy.resendWaitActive,
                textAlign: TextAlign.end,
                style: body,
              ),
            ),
        ],
        if (entry.correlationId != null)
          SupportCodeDetails(
            correlationId: entry.correlationId!,
            color: scheme.onSurface,
            alignEnd: true,
          ),
      ],
    );
  }
}

/// Tautan "Detail" yang membuka `correlation_id` sebagai "Kode bantuan"
/// (bisa dipilih/disalin). Tidak tampil default (VQA-31).
class SupportCodeDetails extends StatefulWidget {
  const SupportCodeDetails({
    super.key,
    required this.correlationId,
    required this.color,
    this.alignEnd = false,
  });

  final String correlationId;
  final Color color;
  final bool alignEnd;

  @override
  State<SupportCodeDetails> createState() => _SupportCodeDetailsState();
}

class _SupportCodeDetailsState extends State<SupportCodeDetails> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: widget.alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          expanded: _open,
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: widget.color,
              minimumSize: const Size(
                AppSizes.minTouchTarget,
                AppSizes.minTouchTarget,
              ),
            ),
            onPressed: () => setState(() => _open = !_open),
            child: const Text(ChatCopy.details),
          ),
        ),
        if (_open)
          SelectableText(
            '${ChatCopy.supportCode}: ${widget.correlationId}',
            style: textTheme.bodySmall?.copyWith(color: widget.color),
          ),
      ],
    );
  }
}

/// Jenis [MessageProblemCard].
enum MessageProblemKind { processFailed, uncertain }

/// `MessageProblemCard` (D2): status **setelah** `202`.
/// - `processFailed`: kartu merah, isi `safe_message`, aksi "Tulis ulang"
///   (hanya mengisi kotak tulis, R2).
/// - `uncertain`: kartu kuning, aksi "Muat ulang riwayat" saja; **tanpa**
///   kirim ulang/tulis ulang (mencegah aksi tulis ganda).
class MessageProblemCard extends StatefulWidget {
  const MessageProblemCard({
    super.key,
    required this.kind,
    this.message,
    this.correlationId,
    required this.onAction,
  });

  final MessageProblemKind kind;

  /// `safe_message` untuk `processFailed`; diabaikan untuk `uncertain`.
  final String? message;
  final String? correlationId;

  /// Tulis ulang (`processFailed`) atau Muat ulang riwayat (`uncertain`).
  /// `true` = pengguna menutup dialog tanpa memakai aksinya, jadi fokus
  /// dikembalikan ke tombol (VD-B22).
  final FutureOr<bool> Function() onAction;

  @override
  State<MessageProblemCard> createState() => _MessageProblemCardState();
}

class _MessageProblemCardState extends State<MessageProblemCard> {
  bool _showCode = false;
  final _actionKey = GlobalKey();
  final _actionFocus = FocusNode();

  @override
  void dispose() {
    _actionFocus.dispose();
    super.dispose();
  }

  Future<void> _runAction() async {
    final returnFocus = await widget.onAction();
    if (!returnFocus || !mounted) return;
    _actionFocus.requestFocus();
    _actionKey.currentContext?.findRenderObject()?.sendSemanticsEvent(
      const FocusSemanticEvent(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final message = widget.message;
    final correlationId = widget.correlationId;
    final scheme = Theme.of(context).colorScheme;
    final sanctuary = SanctuaryTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final failed = kind == MessageProblemKind.processFailed;
    final background = failed
        ? scheme.errorContainer
        : sanctuary.warningContainer;
    final foreground = failed
        ? scheme.onErrorContainer
        : sanctuary.onWarningContainer;
    final iconColor = failed ? scheme.error : sanctuary.warning;
    final title = failed
        ? ChatCopy.processFailedTitle
        : ChatCopy.uncertainTitle;
    final body = failed
        ? (message ?? ChatCopy.processFailedTitle)
        : ChatCopy.uncertainBody;
    final actionStyle = TextButton.styleFrom(
      foregroundColor: foreground,
      minimumSize: const Size(AppSizes.minTouchTarget, AppSizes.minTouchTarget),
    );
    return Semantics(
      container: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(SanctuaryRadius.medium),
          ),
          child: Padding(
            padding: const EdgeInsets.all(SanctuarySpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HyeraIcon(
                      failed ? HyeraIcons.alert : HyeraIcons.help,
                      size: 20,
                      color: iconColor,
                    ),
                    const SizedBox(width: SanctuarySpacing.xs),
                    Expanded(
                      child: Text(
                        title,
                        style: textTheme.labelLarge?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  body,
                  style: textTheme.bodyMedium?.copyWith(color: foreground),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    children: [
                      if (correlationId != null)
                        Semantics(
                          expanded: _showCode,
                          child: TextButton(
                            style: actionStyle,
                            onPressed: () =>
                                setState(() => _showCode = !_showCode),
                            child: const Text(ChatCopy.details),
                          ),
                        ),
                      TextButton.icon(
                        key: _actionKey,
                        focusNode: _actionFocus,
                        style: actionStyle,
                        onPressed: _runAction,
                        icon: HyeraIcon(
                          failed ? HyeraIcons.edit : HyeraIcons.history,
                        ),
                        label: Text(
                          failed ? ChatCopy.rewrite : ChatCopy.reloadHistory,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_showCode && correlationId != null)
                  SelectableText(
                    '${ChatCopy.supportCode}: $correlationId',
                    style: textTheme.bodySmall?.copyWith(color: foreground),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu konfirmasi (VD-05). Tombol hanya memanggil [onAnswer] sekali;
/// hasilnya adalah jawaban asisten di pesan berikutnya, bukan tebakan App.
class ConfirmationCard extends StatefulWidget {
  const ConfirmationCard({
    super.key,
    required this.confirmation,
    required this.answer,
    required this.now,
    required this.enabled,
    required this.onAnswer,
  });

  final Confirmation confirmation;

  /// Jawaban yang sudah dikirim untuk kartu ini (nonaktif).
  final ConfirmationAnswer? answer;
  final DateTime Function() now;

  /// `false` selama ada pesan aktif lain.
  final bool enabled;
  final void Function(ConfirmationAnswer) onAnswer;

  @override
  State<ConfirmationCard> createState() => _ConfirmationCardState();
}

class _ConfirmationCardState extends State<ConfirmationCard> {
  Timer? _expiry;

  @override
  void initState() {
    super.initState();
    _scheduleExpiry();
  }

  @override
  void didUpdateWidget(ConfirmationCard old) {
    super.didUpdateWidget(old);
    if (old.confirmation.expiresAt != widget.confirmation.expiresAt) {
      _scheduleExpiry();
    }
  }

  void _scheduleExpiry() {
    _expiry?.cancel();
    final remaining = widget.confirmation.expiresAt.difference(widget.now());
    // Satu timer sekali jalan sampai saat kedaluwarsa (tanpa ticker per detik).
    if (remaining > Duration.zero && remaining < const Duration(hours: 1)) {
      _expiry = Timer(remaining, () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }

  static String _clock(DateTime t) {
    final l = t.toLocal();
    return '${l.hour.toString().padLeft(2, '0')}:'
        '${l.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.confirmation;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final expired = c.isExpiredAt(widget.now());
    final answered = widget.answer != null;
    final active = !expired && !answered;
    final String note;
    if (answered) {
      note =
          'Jawaban "${widget.answer == ConfirmationAnswer.yes ? 'Ya' : 'Batal'}"'
          ' terkirim. Hasilnya ada di balasan HYERA berikutnya.';
    } else if (expired) {
      note =
          'Konfirmasi kedaluwarsa. Tulis ulang permintaan bila masih '
          'diperlukan.';
    } else {
      note = 'Berlaku sampai ${_clock(c.expiresAt)}.';
    }
    return Semantics(
      container: true,
      label: 'Kartu konfirmasi',
      child: Card(
        margin: EdgeInsets.zero,
        color: active ? scheme.secondaryContainer : scheme.surfaceContainerHigh,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Konfirmasi', style: textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(c.summary, style: textTheme.bodyLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                note,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  FilledButton(
                    onPressed: active && widget.enabled
                        ? () => widget.onAnswer(ConfirmationAnswer.yes)
                        : null,
                    child: const Text('Ya'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  OutlinedButton(
                    onPressed: active && widget.enabled
                        ? () => widget.onAnswer(ConfirmationAnswer.no)
                        : null,
                    child: const Text('Batal'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Copy D4 + W3.
abstract final class NewMessagesCopy {
  /// Label tombol (W3); tombol ini menggantikan pill "Pesan baru".
  static const label = 'Ke pesan terbaru';
  static const announce = 'Pesan baru dari HYERA';
  static String semantics(int unseen) => unseen <= 0
      ? label
      : unseen == 1
      ? '$label, 1 pesan baru'
      : '$label, $unseen pesan baru';
}

/// `ScrollToLatestButton` (W3, menggantikan `NewMessagesPill`): tombol bulat
/// kecil panah bawah di kanan bawah daftar. Muncul saat posisi baca lebih
/// dari satu tinggi layar dari dasar atau ada jawaban baru yang belum
/// terlihat; badge memuat jumlah jawaban baru. Area sentuh 48 dp. Muncul
/// fade + geser naik 8 dp (180 ms; reduced motion langsung). Live region
/// diumumkan sekali saat ada jawaban baru.
class ScrollToLatestButton extends StatelessWidget {
  const ScrollToLatestButton({
    super.key,
    required this.visible,
    required this.unseen,
    required this.onTap,
  });

  final bool visible;

  /// Jumlah jawaban baru yang belum terlihat (0 = tanpa badge).
  final int unseen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = SanctuaryMotion.resolve(context, SanctuaryMotion.micro);
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.2),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: !visible
          ? const SizedBox.shrink()
          : Semantics(
              key: const ValueKey('scroll-to-latest'),
              container: true,
              liveRegion: unseen > 0,
              button: true,
              label: NewMessagesCopy.semantics(unseen),
              onTap: onTap,
              excludeSemantics: true,
              child: SizedBox.square(
                dimension: AppSizes.minTouchTarget,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Material(
                      color: scheme.primary,
                      shape: const CircleBorder(),
                      elevation: 3,
                      shadowColor: scheme.shadow,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onTap,
                        child: SizedBox.square(
                          dimension: 40,
                          child: Center(
                            child: HyeraIcon(
                              HyeraIcons.down,
                              size: 20,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (unseen > 0)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: scheme.error,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 20,
                              minHeight: 20,
                            ),
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                                child: Text(
                                  unseen > 99 ? '99+' : '$unseen',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: scheme.onError,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// `DayDivider` (W2): chip kecil di tengah antara pesan beda hari. Tidak
/// lengket. Semantik: judul agar pembaca layar bisa melompat antar-hari.
class DayDivider extends StatelessWidget {
  const DayDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: SanctuarySpacing.md),
      child: Center(
        child: Semantics(
          header: true,
          label: label,
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(SanctuaryRadius.small),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SanctuarySpacing.sm,
                vertical: SanctuarySpacing.xxs,
              ),
              child: Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Jam kecil `HH.mm` (W1) untuk bubble dan jawaban HYERA.
class ClockLabel extends StatelessWidget {
  const ClockLabel({super.key, required this.time, this.color});

  final DateTime time;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      formatClock(time),
      style: theme.textTheme.labelSmall?.copyWith(
        fontSize: 11,
        color: color ?? theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
