import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/finance_models.dart';
import 'finance_copy.dart';
import 'finance_widgets.dart';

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
