import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/backend/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/hyera_persona.dart';
import '../domain/chat_entry.dart';

/// Pesan user (bubble tinted) — teks bisa dipilih lewat `SelectionArea`
/// induk. URL tampil sebagai teks biasa (tidak ada tautan aktif).
class UserBubble extends StatelessWidget {
  const UserBubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(SanctuaryRadius.card),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Text(text, style: TextStyle(color: scheme.onPrimaryContainer)),
        ),
      ),
    );
  }
}

/// Jawaban asisten: teks bersih di atas latar (tanpa bubble) dengan avatar.
class AssistantMessage extends StatelessWidget {
  const AssistantMessage({super.key, required this.text, this.footer});

  final String text;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return ConstrainedBox(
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
                Text(text, style: textTheme.bodyLarge),
                if (footer != null)
                  Text(
                    footer!,
                    style: textTheme.labelSmall?.copyWith(color: muted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Status satu pesan. Tanpa persentase: indikator hanya "sedang berjalan".
class JobStatusView extends StatelessWidget {
  const JobStatusView({super.key, required this.entry});

  final ChatEntry entry;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (entry.status) {
      ChatEntryStatus.sending => ('Mengirim…', Icons.schedule),
      ChatEntryStatus.queued => ('Antre', Icons.hourglass_empty),
      ChatEntryStatus.running =>
        entry.cancelRequested
            ? ('Menghentikan…', Icons.autorenew)
            : ('Diproses', Icons.autorenew),
      ChatEntryStatus.done => ('Selesai', Icons.done_all),
      ChatEntryStatus.error => ('Gagal', Icons.error_outline),
      ChatEntryStatus.unknown => ('Belum diketahui', Icons.help_outline),
      ChatEntryStatus.cancelled => ('Dibatalkan', Icons.cancel_outlined),
    };
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      label: 'Status pesan: $label',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

/// Teks panduan untuk hasil tidak pasti (§2: jujur soal ketidakpastian).
const outcomeUnknownText =
    'Hasil tidak pasti, periksa Tasks/Keuangan atau tanya Hyera.';

/// Teks jujur di samping tombol Hentikan (§4.3).
const cancelHonestyText =
    'Hentikan hanya berhenti menunggu. Aksi yang sudah berjalan mungkin '
    'tetap terjadi.';

/// Kartu pesan bermasalah: gagal, status belum diketahui, atau dibatalkan.
class ProblemCard extends StatelessWidget {
  const ProblemCard({
    super.key,
    required this.message,
    this.correlationId,
    this.outcomeUnknown = false,
    this.actions = const [],
  });

  final String message;
  final String? correlationId;
  final bool outcomeUnknown;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final style = textTheme.bodyMedium?.copyWith(
      color: scheme.onErrorContainer,
    );
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: style),
            if (outcomeUnknown) Text(outcomeUnknownText, style: style),
            if (correlationId != null)
              Text(
                'ID: $correlationId',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onErrorContainer,
                ),
              ),
            if (actions.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(spacing: AppSpacing.sm, children: actions),
              ),
          ],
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
