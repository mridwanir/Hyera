import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/util/date_format.dart';
import '../application/finance_privacy.dart';
import '../domain/decimal_format.dart';
import '../domain/finance_models.dart';
import 'finance_copy.dart';

const financeGap = SizedBox(height: SanctuarySpacing.sm);

/// `19 Des 2026, 16.05` (waktu lokal), tanpa klaim realtime.
String formatDateTime(DateTime t) {
  final l = t.toLocal();
  final hh = l.hour.toString().padLeft(2, '0');
  final mm = l.minute.toString().padLeft(2, '0');
  return '${formatDate(l)}, $hh.$mm';
}

/// `2026-12-18` → `18 Des 2026`; teks lain dikembalikan apa adanya.
String formatIsoDate(String iso) {
  final d = DateTime.tryParse(iso);
  return d == null ? iso : formatDate(d);
}

/// **Satu-satunya jalur render angka Finance.** Saat tersamar, nilai asli
/// tidak pernah dibangun ([visible] baru dipanggil bila terlihat), semantik
/// hanya membaca "Nilai disembunyikan", dan teks tidak dapat dipilih/disalin.
class PrivateText extends ConsumerWidget {
  const PrivateText({
    super.key,
    required this.visible,
    required this.hidden,
    this.style,
    this.textAlign,
    this.semanticsPrefix,
  });

  final String Function() visible;
  final String hidden;
  final TextStyle? style;
  final TextAlign? textAlign;

  /// Nama metrik untuk pembaca layar saat tersamar.
  final String? semanticsPrefix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(financeHiddenProvider)) {
      return Semantics(
        label: semanticsPrefix == null
            ? FinanceCopy.hiddenValue
            : '$semanticsPrefix: ${FinanceCopy.hiddenValue}',
        excludeSemantics: true,
        child: Text(hidden, style: style, textAlign: textAlign),
      );
    }
    return Text(visible(), style: style, textAlign: textAlign);
  }
}

/// Uang tersamar. `null` = tidak tersedia (bukan nol dan bukan tersamar).
class PrivateMoney extends StatelessWidget {
  const PrivateMoney(
    this.money, {
    super.key,
    this.style,
    this.textAlign,
    this.showPlus = false,
    this.semanticsPrefix,
  });

  final Money? money;
  final TextStyle? style;
  final TextAlign? textAlign;
  final bool showPlus;
  final String? semanticsPrefix;

  @override
  Widget build(BuildContext context) {
    final m = money;
    if (m == null) {
      return Text(FinanceCopy.unavailable, style: style, textAlign: textAlign);
    }
    return PrivateText(
      visible: () => formatAmount(m.amount, m.currency, showPlus: showPlus),
      hidden: Masked.money(m.currency),
      style: style,
      textAlign: textAlign,
      semanticsPrefix: semanticsPrefix,
    );
  }
}

/// Untung/rugi (D2). Tersembunyi: label netral + nilai tersamar, tanpa
/// tanda dan tanpa warna. Terlihat: `Untung +Rp … / +…%`, `Rugi −Rp … / −…%`,
/// nol aktual `Tidak ada untung/rugi`, tidak tersedia `Belum tersedia`.
/// Makna tidak hanya lewat warna; rugi tetap bernada tenang.
class ProfitLossText extends ConsumerWidget {
  const ProfitLossText({super.key, this.pnl, this.pct, this.style});

  final Money? pnl;
  final String? pct;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pnl = this.pnl;
    final pct = this.pct;
    if (pnl == null && pct == null) {
      return Text(FinanceCopy.unavailable, style: style);
    }
    if (ref.watch(financeHiddenProvider)) {
      final parts = [
        ?(pnl == null ? null : Masked.money(pnl.currency)),
        if (pct != null) Masked.percent,
      ];
      return Semantics(
        label: '${FinanceCopy.profitLoss}: ${FinanceCopy.hiddenValue}',
        excludeSemantics: true,
        child: Text(
          '${FinanceCopy.profitLoss} ${parts.join(' / ')}',
          style: style,
        ),
      );
    }
    final basis = DecimalText.tryParse(pnl?.amount ?? pct!);
    if (basis == null) return Text(FinanceCopy.unavailable, style: style);
    if (basis.isZero) return Text(FinanceCopy.noProfitLoss, style: style);
    final scheme = Theme.of(context).colorScheme;
    final label = basis.isPositive ? FinanceCopy.profit : FinanceCopy.loss;
    final money = pnl == null
        ? null
        : formatAmount(pnl.amount, pnl.currency, showPlus: true);
    final percent = pct == null ? null : formatPercent(pct, showSign: true);
    return Text(
      '$label ${[?money, ?percent].join(' / ')}',
      style: (style ?? const TextStyle()).copyWith(
        color: basis.isPositive ? scheme.primary : scheme.onSurfaceVariant,
      ),
    );
  }
}

/// Tombol privasi (komponen sama di S08 dan S08b).
class FinancePrivacyControl extends ConsumerWidget {
  const FinancePrivacyControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(financeHiddenProvider);
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: ref.read(financeHiddenProvider.notifier).toggle,
        child: Text(hidden ? FinanceCopy.show : FinanceCopy.hide),
      ),
    );
  }
}

/// Judul bagian.
class FinanceSectionTitle extends StatelessWidget {
  const FinanceSectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: SanctuarySpacing.xs),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: Theme.of(context).textTheme.titleSmall),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Baris label–nilai. Label dan nilai dibaca bersama; nilai boleh membungkus
/// pada layar sempit atau teks 200%.
class FinanceRow extends StatelessWidget {
  const FinanceRow(this.label, this.value, {super.key});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 4, child: Text(label, style: text.bodyMedium)),
            const SizedBox(width: SanctuarySpacing.xs),
            Expanded(
              flex: 5,
              child: Align(
                alignment: Alignment.centerRight,
                child: DefaultTextStyle.merge(
                  textAlign: TextAlign.end,
                  style: text.bodyMedium,
                  child: value,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu solid berisi [children].
class FinanceCard extends StatelessWidget {
  const FinanceCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(SanctuarySpacing.md),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    ),
  );
}

/// Kerangka netral saat memuat (tanpa animasi).
class SectionSkeleton extends StatelessWidget {
  const SectionSkeleton({super.key, this.lines = 3});

  final int lines;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Semantics(
      label: FinanceCopy.loading,
      liveRegion: true,
      excludeSemantics: true,
      child: FinanceCard(
        children: [
          for (var i = 0; i < lines; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: FractionallySizedBox(
                widthFactor: i == 0 ? 0.5 : 0.9,
                child: SizedBox(
                  height: 14,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Keadaan kosong/gagal satu bagian. Gagal bukan kosong dan bukan nol.
class SectionMessage extends StatelessWidget {
  const SectionMessage({
    super.key,
    required this.title,
    this.message,
    this.onRetry,
  });

  final String title;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: onRetry != null,
      child: FinanceCard(
        children: [
          Text(title, style: text.titleSmall),
          if (message != null) ...[
            const SizedBox(height: 2),
            Text(message!, style: text.bodyMedium),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: SanctuarySpacing.xs),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text(FinanceCopy.retry),
            ),
          ],
        ],
      ),
    );
  }
}

/// Catatan ringkas bernada tenang (H4): ikon info + satu baris caption; detail
/// sebagai teks kedua yang lebih kecil. Tanpa blok berlatar di tengah kartu.
class FinanceNotice extends StatelessWidget {
  const FinanceNotice(this.title, {super.key, this.body});

  final String title;
  final String? body;

  /// "Sebagian data belum tersedia. Data yang tersedia tetap ditampilkan."
  const FinanceNotice.partial({super.key})
    : title = FinanceCopy.partialTitle,
      body = FinanceCopy.partialBody;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final text = theme.textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: SanctuarySpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: ExcludeSemantics(
              child: Icon(Icons.info_outline, size: 16, color: muted),
            ),
          ),
          const SizedBox(width: SanctuarySpacing.xs),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: title,
                    style: text.bodySmall?.copyWith(
                      color: muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (body != null)
                    TextSpan(
                      text: '\n$body',
                      style: text.labelSmall?.copyWith(color: muted),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Teks keterangan (label/metadata): kecil dan redup (H3).
TextStyle? captionStyle(BuildContext context) {
  final theme = Theme.of(context);
  return theme.textTheme.bodySmall?.copyWith(
    color: theme.colorScheme.onSurfaceVariant,
  );
}

/// Satu metrik: label kecil redup **di atas** nilai (H2). [caption] opsional
/// untuk metadata seperti "Seluruh riwayat". [valueStyle] menentukan tingkat
/// (sekunder/tersier); nilai dirender lewat jalur privasi yang sama.
class FinanceMetric extends StatelessWidget {
  const FinanceMetric({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.valueStyle,
  });

  final String label;
  final Widget value;
  final String? caption;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cap = captionStyle(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: cap),
          DefaultTextStyle.merge(
            style: valueStyle ?? text.titleSmall,
            child: value,
          ),
          if (caption != null) Text(caption!, style: cap),
        ],
      ),
    );
  }
}

/// Grid metrik: 2 kolom bila lebar cukup, 1 kolom saat teks besar (H2).
class FinanceMetricGrid extends StatelessWidget {
  const FinanceMetricGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = SanctuarySpacing.sm;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, c) {
        final one = scale > 1.3 || c.maxWidth < 220;
        final w = one ? c.maxWidth : (c.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: w, child: child),
          ],
        );
      },
    );
  }
}

/// Satu baris posisi/entri (H6): baris pertama judul + nilai utama (tebal),
/// baris kedua detail kecil.
class FinanceEntry extends StatelessWidget {
  const FinanceEntry({
    super.key,
    required this.title,
    required this.value,
    this.details = const [],
    this.note,
  });

  final String title;
  final Widget value;

  /// Pasangan label-nilai kecil (label di atas nilai).
  final List<Widget> details;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: SanctuarySpacing.xs),
      child: FinanceCard(
        children: [
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(title, style: text.titleSmall)),
                const SizedBox(width: SanctuarySpacing.xs),
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: DefaultTextStyle.merge(
                      style: text.titleSmall,
                      textAlign: TextAlign.end,
                      child: value,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: SanctuarySpacing.xs),
            Wrap(
              spacing: SanctuarySpacing.md,
              runSpacing: SanctuarySpacing.xs,
              children: details,
            ),
          ],
          if (note != null) ...[
            const SizedBox(height: SanctuarySpacing.xxs),
            Text(note!, style: captionStyle(context)),
          ],
        ],
      ),
    );
  }
}

/// Detail kecil untuk [FinanceEntry]: label redup di atas nilai bodySmall.
class EntryDetail extends StatelessWidget {
  const EntryDetail(this.label, this.value, {super.key});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) => FinanceMetric(
    label: label,
    value: value,
    valueStyle: Theme.of(context).textTheme.bodySmall,
  );
}
