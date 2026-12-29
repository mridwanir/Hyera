import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/sanctuary_theme.dart';
import '../application/finance_privacy.dart';
import '../domain/finance_models.dart';
import 'finance_copy.dart';
import 'finance_widgets.dart';
import 'visual_scale.dart';

/// Label nilai menurut cakupan (A1). `n` dan `m` dari `coverage` server;
/// cakupan total saja, tidak dipakai untuk kelompok saham/kripto.
String valueLabel(PortfolioCoverage c) {
  if (c.total > 0 && c.valued == 0) return FinanceCopy.valueUnavailable;
  if (c.isPartial) {
    return '${FinanceCopy.valueNow} · ${c.valued}/${c.total} posisi';
  }
  return FinanceCopy.valueNow;
}

/// Catatan cakupan/bagian gagal. Satu notice saja (tanpa notice ganda).
Widget? portfolioNotice(ReadEnvelope<PortfolioPayload> env) {
  final p = env.payload;
  if (p == null) return null;
  final positions =
      p.coverage.isPartial ||
      env.hasReason('price_missing') ||
      env.hasReason('fx_missing');
  if (positions) {
    return const FinanceNotice(
      FinanceCopy.positionsPartial,
      body: FinanceCopy.positionsPartialDetail,
    );
  }
  if (env.isPartial) return const FinanceNotice.partial();
  return null;
}

/// Waktu harga dari server. Tidak mengklaim realtime; basi/tidak diketahui
/// mengikuti `freshness` dan `source_as_of`.
String priceTimeLine(ReadEnvelope<PortfolioPayload> env) {
  final t = env.sourceAsOf['prices'];
  if (t == null) return FinanceCopy.priceTimeUnknown;
  final time = formatShortDateTime(t);
  return env.freshness == Freshness.stale
      ? '${FinanceCopy.priceStale} · $time'
      : '${FinanceCopy.priceTime} $time';
}

/// Headline nilai: label cakupan (caption redup) di atas nilai besar, atau
/// "Nilai belum tersedia". Satu-satunya angka berukuran headline per kartu (H1).
class ValueHeadline extends StatelessWidget {
  const ValueHeadline({super.key, required this.label, required this.value});

  final String label;
  final Money? value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: captionStyle(context)),
          if (value == null)
            Text(FinanceCopy.valueUnavailable, style: text.titleMedium)
          else
            PrivateMoney(value, style: text.headlineSmall),
        ],
      ),
    );
  }
}

/// V3 (halaman Total S08b): donat alokasi Saham/Kripto dan legendanya.
///
/// Donat hanya bila status amplop `ok`, `coverage.valued == coverage.total`,
/// dan nilai kedua kelompok serta total valid (A2). Selain itu: legenda teks
/// dengan nilai server, tanpa donat. Bagian kelompok terhadap total diambil
/// dari **total server**; App tidak menjumlah kelompok dan tidak menulis
/// persen. Tersamar: cincin netral utuh dan legenda `Rp ••••`.
class AllocationBlock extends ConsumerWidget {
  const AllocationBlock({super.key, required this.env});

  final ReadEnvelope<PortfolioPayload> env;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = env.payload!;
    final hidden = ref.watch(financeHiddenProvider);
    final eligible =
        env.status == ReadStatus.ok && p.coverage.valued == p.coverage.total;
    final shares = eligible && !hidden
        ? VisualScale.donut(
            first: p.stocks.valueNow?.amount,
            second: p.crypto.valueNow?.amount,
            total: p.total.valueNow?.amount,
          )
        : null;
    final ring = eligible && (hidden || shares != null);
    final scheme = Theme.of(context).colorScheme;
    final second = SanctuaryTheme.of(context).chartSecondary;
    final neutral = scheme.outline.withValues(alpha: 0.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ring) ...[
          Center(
            child: hidden
                ? const DonutRing.placeholder()
                : DonutRing(
                    shares: shares!,
                    firstColor: scheme.primary,
                    secondColor: second,
                  ),
          ),
          const SizedBox(height: SanctuarySpacing.sm),
        ],
        _LegendRow(
          color: hidden ? neutral : scheme.primary,
          label: FinanceCopy.stocks,
          value: p.stocks.valueNow,
        ),
        const SizedBox(height: SanctuarySpacing.xxs),
        _LegendRow(
          color: hidden ? neutral : second,
          label: FinanceCopy.crypto,
          value: p.crypto.valueNow,
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final Money? value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ExcludeSemantics(
            child: DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: const SizedBox.square(dimension: 12),
            ),
          ),
          const SizedBox(width: SanctuarySpacing.xs),
          Expanded(child: Text(label, style: text.bodyMedium)),
          const SizedBox(width: SanctuarySpacing.xs),
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: PrivateMoney(
                value,
                style: text.bodyMedium,
                textAlign: TextAlign.end,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// V4: batang hasil divergen untuk satu posisi. `pct` null → "Hasil belum
/// tersedia" tanpa batang (bukan nol). Tersamar: batang netral simetris.
class ResultBar extends ConsumerWidget {
  const ResultBar({super.key, required this.pct, required this.domain});

  final String? pct;

  /// Skala simetris halaman ini (|persen| valid terbesar).
  final VisualDomain? domain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = pct;
    if (p == null) {
      return Text(FinanceCopy.resultUnavailable, style: captionStyle(context));
    }
    if (ref.watch(financeHiddenProvider)) {
      return const DivergentBar.placeholder();
    }
    final value = VisualScale.divergent(p, domain);
    if (value == null) return const SizedBox.shrink();
    return DivergentBar(
      value: value,
      positiveColor: SanctuaryTheme.of(context).success,
      negativeColor: Theme.of(context).colorScheme.error,
    );
  }
}

/// Catatan skala V4, satu kali per halaman, hanya saat batang nyata tampil.
class ScaleNote extends ConsumerWidget {
  const ScaleNote({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(financeHiddenProvider)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: SanctuarySpacing.xs),
      child: Text(FinanceCopy.scaleNote, style: captionStyle(context)),
    );
  }
}

/// Kartu Portofolio di S08: satu target navigasi ke S08b, tanpa kontrol
/// bersarang. Headline = nilai; hasil belum terealisasi, saham, dan kripto
/// sekunder (design §2).
class PortfolioSummaryCard extends StatelessWidget {
  const PortfolioSummaryCard({super.key, required this.env});

  final ReadEnvelope<PortfolioPayload> env;

  @override
  Widget build(BuildContext context) {
    final p = env.payload!;
    final text = Theme.of(context).textTheme;
    final noneValued = p.coverage.total > 0 && p.coverage.valued == 0;
    final notice = portfolioNotice(env);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(SanctuaryRadius.card),
        onTap: () => context.push(AppRoutes.financePortfolio),
        child: Padding(
          padding: const EdgeInsets.all(SanctuarySpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Membungkus pada layar sempit atau teks 200%.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: SanctuarySpacing.xs,
                children: [
                  Semantics(
                    header: true,
                    child: Text(FinanceCopy.portfolio, style: text.titleMedium),
                  ),
                  Text('${FinanceCopy.viewDetail} ›', style: text.labelLarge),
                ],
              ),
              const SizedBox(height: SanctuarySpacing.xs),
              ValueHeadline(
                label: noneValued
                    ? FinanceCopy.valueNow
                    : valueLabel(p.coverage),
                value: noneValued ? null : p.total.valueNow,
              ),
              const SizedBox(height: SanctuarySpacing.sm),
              FinanceMetric(
                label: FinanceCopy.unrealized,
                value: ProfitLossText(pnl: p.total.unrealized),
              ),
              const SizedBox(height: SanctuarySpacing.sm),
              FinanceMetricGrid(
                children: [
                  FinanceMetric(
                    label: FinanceCopy.stocks,
                    value: PrivateMoney(p.stocks.valueNow),
                  ),
                  FinanceMetric(
                    label: FinanceCopy.crypto,
                    value: PrivateMoney(p.crypto.valueNow),
                  ),
                ],
              ),
              const SizedBox(height: SanctuarySpacing.sm),
              Text(priceTimeLine(env), style: captionStyle(context)),
              ?notice,
            ],
          ),
        ),
      ),
    );
  }
}
