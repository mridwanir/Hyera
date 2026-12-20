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
    return 'Nilai terukur · ${c.valued} dari ${c.total} posisi';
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
  final time = formatDateTime(t);
  return env.freshness == Freshness.stale
      ? '${FinanceCopy.priceStale} · $time'
      : '${FinanceCopy.priceTime}: $time';
}

/// Headline nilai: label cakupan + nilai (atau "Nilai belum tersedia").
class ValueHeadline extends StatelessWidget {
  const ValueHeadline({
    super.key,
    required this.label,
    required this.value,
    this.large = true,
  });

  final String label;
  final Money? value;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.bodySmall),
          if (value == null)
            Text(FinanceCopy.valueUnavailable, style: text.titleMedium)
          else
            PrivateMoney(
              value,
              style: large ? text.headlineSmall : text.titleMedium,
            ),
        ],
      ),
    );
  }
}

/// Kartu Portofolio di S08: satu target navigasi ke S08b, tanpa kontrol
/// bersarang.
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
              const SizedBox(height: SanctuarySpacing.xs),
              FinanceRow(
                FinanceCopy.unrealized,
                ProfitLossText(pnl: p.total.unrealized),
              ),
              FinanceRow(FinanceCopy.stocks, PrivateMoney(p.stocks.valueNow)),
              FinanceRow(FinanceCopy.crypto, PrivateMoney(p.crypto.valueNow)),
              const SizedBox(height: SanctuarySpacing.xxs),
              Text(priceTimeLine(env), style: text.bodySmall),
              ?notice,
            ],
          ),
        ),
      ),
    );
  }
}
