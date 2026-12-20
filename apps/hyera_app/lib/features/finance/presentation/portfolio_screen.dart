import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../overview/presentation/aurora_page.dart';
import '../application/finance_controllers.dart';
import '../domain/decimal_format.dart';
import '../domain/finance_models.dart';
import 'finance_copy.dart';
import 'finance_widgets.dart';
import 'portfolio_widgets.dart';

enum _PortfolioTab {
  stocks(FinanceCopy.stocks),
  crypto(FinanceCopy.crypto),
  dividends(FinanceCopy.dividends),
  realized(FinanceCopy.realized);

  const _PortfolioTab(this.label);

  final String label;
}

/// S08b Detail Portofolio: ringkasan + empat tab. Privasi dibagi dengan S08;
/// berpindah layar atau tab tidak mengubahnya.
class PortfolioScreen extends ConsumerStatefulWidget {
  const PortfolioScreen({super.key});

  @override
  ConsumerState<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends ConsumerState<PortfolioScreen> {
  var _tab = _PortfolioTab.stocks;

  Future<void> _refresh() async {
    final outcome = await ref.read(financePortfolioProvider.notifier).refresh();
    if (!mounted) return;
    final message = switch (outcome) {
      RefreshOutcome.updated => FinanceCopy.refreshUpdated,
      RefreshOutcome.cached => FinanceCopy.refreshCached,
      RefreshOutcome.loaded => FinanceCopy.refreshLoaded,
      RefreshOutcome.rateLimited => FinanceCopy.refreshRateLimited,
      RefreshOutcome.failed => FinanceCopy.refreshFailed,
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(financePortfolioProvider);
    final env = s.data;
    final List<Widget> content;
    if (env == null) {
      content = [
        if (s.error == null)
          const SectionSkeleton(lines: 5)
        else
          SectionMessage(
            title: FinanceCopy.portfolioFailed,
            message: s.error!.safeMessage,
            onRetry: ref.read(financePortfolioProvider.notifier).load,
          ),
      ];
    } else if (env.status == ReadStatus.empty) {
      content = const [SectionMessage(title: FinanceCopy.noPortfolio)];
    } else {
      content = [
        _Overview(env: env),
        financeGap,
        _TabBar(selected: _tab, onSelected: (t) => setState(() => _tab = t)),
        financeGap,
        _TabContent(tab: _tab, env: env),
        financeGap,
        const _DiscussInChat(),
      ];
    }
    return AuroraPage(
      title: FinanceCopy.portfolioDetail,
      detail: true,
      onRefresh: _refresh,
      children: [const FinancePrivacyControl(), ...content],
    );
  }
}

// --- Ringkasan -------------------------------------------------------------

class _Overview extends StatelessWidget {
  const _Overview({required this.env});

  final ReadEnvelope<PortfolioPayload> env;

  @override
  Widget build(BuildContext context) {
    final p = env.payload!;
    final t = p.total;
    final text = Theme.of(context).textTheme;
    final noneValued = p.coverage.total > 0 && p.coverage.valued == 0;
    final notice = portfolioNotice(env);
    final scheme = Theme.of(context).colorScheme;
    return FinanceCard(
      children: [
        Semantics(
          header: true,
          child: Text(FinanceCopy.portfolio, style: text.titleMedium),
        ),
        const SizedBox(height: SanctuarySpacing.xs),
        // Tingkat 1: satu angka utama.
        ValueHeadline(
          label: noneValued ? FinanceCopy.valueNow : valueLabel(p.coverage),
          value: noneValued ? null : t.valueNow,
        ),
        const SizedBox(height: SanctuarySpacing.sm),
        // Tingkat 2: total hasil disorot (nilai dari server).
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(SanctuaryRadius.small),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SanctuarySpacing.sm,
              vertical: SanctuarySpacing.xs,
            ),
            child: SizedBox(
              width: double.infinity,
              child: FinanceMetric(
                label: FinanceCopy.totalReturn,
                value: ProfitLossText(pnl: t.totalReturn),
                valueStyle: text.titleMedium,
              ),
            ),
          ),
        ),
        const SizedBox(height: SanctuarySpacing.sm),
        // Tingkat 3: metrik lain, kecil.
        FinanceMetricGrid(
          children: [
            FinanceMetric(
              label: FinanceCopy.costActive,
              value: PrivateMoney(t.costActive),
              valueStyle: text.bodyMedium,
            ),
            FinanceMetric(
              label: FinanceCopy.unrealized,
              value: ProfitLossText(pnl: t.unrealized),
              valueStyle: text.bodyMedium,
            ),
            FinanceMetric(
              label: FinanceCopy.realized,
              caption: FinanceCopy.allHistory,
              value: ProfitLossText(pnl: t.realized),
              valueStyle: text.bodyMedium,
            ),
            FinanceMetric(
              label: FinanceCopy.dividends,
              caption: FinanceCopy.allHistory,
              value: PrivateMoney(t.dividends),
              valueStyle: text.bodyMedium,
            ),
          ],
        ),
        const SizedBox(height: SanctuarySpacing.sm),
        Text(priceTimeLine(env), style: captionStyle(context)),
        ?notice,
      ],
    );
  }
}

/// Empat tab terbaca penuh pada layar normal (tanpa menggulir); pada teks besar
/// jatuh ke baris yang dapat digulir mendatar.
class _TabBar extends StatelessWidget {
  const _TabBar({required this.selected, required this.onSelected});

  final _PortfolioTab selected;
  final ValueChanged<_PortfolioTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final compact = scale <= 1.15;
    final text = Theme.of(context).textTheme;
    final button = SegmentedButton<_PortfolioTab>(
      showSelectedIcon: false,
      style: compact
          ? ButtonStyle(
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 4),
              ),
              textStyle: WidgetStatePropertyAll(text.labelMedium),
              visualDensity: VisualDensity.compact,
            )
          : null,
      segments: [
        for (final t in _PortfolioTab.values)
          ButtonSegment(
            value: t,
            label: Text(t.label, maxLines: 1, softWrap: false),
          ),
      ],
      selected: {selected},
      onSelectionChanged: (v) => onSelected(v.first),
    );
    if (compact) return SizedBox(width: double.infinity, child: button);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: button,
    );
  }
}

// --- Tab -------------------------------------------------------------------

class _TabContent extends ConsumerWidget {
  const _TabContent({required this.tab, required this.env});

  final _PortfolioTab tab;
  final ReadEnvelope<PortfolioPayload> env;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = env.payload!;
    void retry() => ref.read(financePortfolioProvider.notifier).load();
    return switch (tab) {
      _PortfolioTab.stocks => _StocksTab(p: p, env: env, onRetry: retry),
      _PortfolioTab.crypto => _CryptoTab(p: p, env: env, onRetry: retry),
      _PortfolioTab.dividends => _DividendsTab(p: p, env: env, onRetry: retry),
      _PortfolioTab.realized => _RealizedTab(p: p, env: env, onRetry: retry),
    };
  }
}

Widget _failed(String title, VoidCallback onRetry) =>
    SectionMessage(title: title, onRetry: onRetry);

class _GroupSummary extends StatelessWidget {
  const _GroupSummary(this.totals);

  final PortfolioTotals totals;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return FinanceCard(
      children: [
        FinanceMetric(
          label: FinanceCopy.valueNow,
          value: PrivateMoney(totals.valueNow),
          valueStyle: text.titleMedium,
        ),
        const SizedBox(height: SanctuarySpacing.sm),
        FinanceMetricGrid(
          children: [
            FinanceMetric(
              label: FinanceCopy.costActive,
              value: PrivateMoney(totals.costActive),
              valueStyle: text.bodyMedium,
            ),
            FinanceMetric(
              label: FinanceCopy.unrealized,
              value: ProfitLossText(pnl: totals.unrealized),
              valueStyle: text.bodyMedium,
            ),
          ],
        ),
      ],
    );
  }
}

class _StocksTab extends StatelessWidget {
  const _StocksTab({required this.p, required this.env, required this.onRetry});

  final PortfolioPayload p;
  final ReadEnvelope<PortfolioPayload> env;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final list = p.stockPositions;
    if (list == null || env.sectionFailed('stocks')) {
      return _failed(FinanceCopy.stocksFailed, onRetry);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GroupSummary(p.stocks),
        financeGap,
        if (list.isEmpty)
          const SectionMessage(title: FinanceCopy.noStocks)
        else
          for (final s in list) _StockRow(s),
      ],
    );
  }
}

class _StockRow extends StatelessWidget {
  const _StockRow(this.s);

  final StockPosition s;

  @override
  Widget build(BuildContext context) {
    final missing = s.price == null;
    final lots = EntryDetail(
      FinanceCopy.lotsLeft,
      PrivateText(
        visible: () => '${formatDecimal(s.lots)} lot',
        hidden: Masked.lot,
      ),
    );
    final avg = EntryDetail(FinanceCopy.avgBuy, PrivateMoney(s.avgPrice));
    if (missing) {
      return FinanceEntry(
        title: s.symbol,
        value: const Text(FinanceCopy.priceMissing),
        details: [lots, avg],
        note: FinanceCopy.positionValueMissing,
      );
    }
    return FinanceEntry(
      title: s.symbol,
      value: PrivateMoney(s.value),
      details: [
        lots,
        avg,
        EntryDetail(FinanceCopy.priceNow, PrivateMoney(s.price)),
        EntryDetail(
          FinanceCopy.profitLoss,
          ProfitLossText(pnl: s.pnl, pct: s.pnlPct),
        ),
      ],
    );
  }
}

class _CryptoTab extends StatelessWidget {
  const _CryptoTab({required this.p, required this.env, required this.onRetry});

  final PortfolioPayload p;
  final ReadEnvelope<PortfolioPayload> env;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final list = p.cryptoPositions;
    if (list == null || env.sectionFailed('crypto')) {
      return _failed(FinanceCopy.cryptoFailed, onRetry);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GroupSummary(p.crypto),
        financeGap,
        _FxCard(p.fx),
        financeGap,
        if (list.isEmpty)
          const SectionMessage(title: FinanceCopy.noCrypto)
        else
          for (final c in list) _CryptoRow(c),
      ],
    );
  }
}

/// Kurs hanya di tab Kripto. Waktu kurs dari `fx.as_of`, bukan waktu harga.
class _FxCard extends StatelessWidget {
  const _FxCard(this.fx);

  final FxRate? fx;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rate = fx?.rate;
    if (fx == null || rate == null) {
      return const SectionMessage(title: FinanceCopy.fxUnavailable);
    }
    return FinanceCard(
      children: [
        FinanceMetric(
          label: FinanceCopy.fx,
          value: PrivateText(
            visible: () => 'Rp ${formatDecimal(rate)}',
            hidden: Masked.idr,
          ),
          valueStyle: text.titleSmall,
        ),
        Text(FinanceCopy.fxHelp, style: captionStyle(context)),
        if (fx!.asOf != null)
          Text(formatDateTime(fx!.asOf!), style: captionStyle(context)),
      ],
    );
  }
}

class _CryptoRow extends StatelessWidget {
  const _CryptoRow(this.c);

  final CryptoPosition c;

  @override
  Widget build(BuildContext context) {
    final qty = EntryDetail(
      FinanceCopy.coinsLeft,
      PrivateText(
        visible: () => '${formatDecimal(c.quantity)} koin',
        hidden: Masked.coin,
      ),
    );
    final avg = EntryDetail(FinanceCopy.avgBuy, PrivateMoney(c.avgPriceUsd));
    if (c.priceMissing) {
      return FinanceEntry(
        title: c.symbol,
        value: const Text(FinanceCopy.priceMissing),
        details: [qty, avg],
        note: FinanceCopy.positionValueMissing,
      );
    }
    return FinanceEntry(
      title: c.symbol,
      value: PrivateMoney(c.valueIdr),
      details: [
        qty,
        avg,
        EntryDetail(FinanceCopy.priceNow, PrivateMoney(c.priceUsd)),
        EntryDetail(FinanceCopy.profitLoss, ProfitLossText(pct: c.pnlPct)),
      ],
    );
  }
}

class _DividendsTab extends StatelessWidget {
  const _DividendsTab({
    required this.p,
    required this.env,
    required this.onRetry,
  });

  final PortfolioPayload p;
  final ReadEnvelope<PortfolioPayload> env;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final d = p.dividends;
    if (d == null || env.sectionFailed('dividends')) {
      return _failed(FinanceCopy.dividendsFailed, onRetry);
    }
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FinanceCard(
          children: [
            FinanceMetric(
              label: FinanceCopy.total,
              caption: FinanceCopy.allHistory,
              value: PrivateMoney(d.total),
              valueStyle: text.titleMedium,
            ),
            if (d.bySymbol.isNotEmpty) ...[
              const SizedBox(height: SanctuarySpacing.sm),
              FinanceMetricGrid(
                children: [
                  for (final s in d.bySymbol)
                    FinanceMetric(
                      label: s.symbol,
                      value: PrivateMoney(s.total),
                      valueStyle: text.bodyMedium,
                    ),
                ],
              ),
            ],
          ],
        ),
        financeGap,
        if (d.items.isEmpty)
          const SectionMessage(title: FinanceCopy.noDividends)
        else
          for (final e in d.items)
            FinanceEntry(
              title: '${e.symbol} · ${formatIsoDate(e.date)}',
              value: PrivateMoney(e.total),
              details: [
                EntryDetail(
                  FinanceCopy.lotsLeft,
                  PrivateText(
                    visible: () => '${formatDecimal(e.lots)} lot',
                    hidden: Masked.lot,
                  ),
                ),
                EntryDetail(FinanceCopy.perShare, PrivateMoney(e.perShare)),
              ],
            ),
        if (d.truncated)
          Text(FinanceCopy.listTruncated, style: captionStyle(context)),
      ],
    );
  }
}

class _RealizedTab extends StatelessWidget {
  const _RealizedTab({
    required this.p,
    required this.env,
    required this.onRetry,
  });

  final PortfolioPayload p;
  final ReadEnvelope<PortfolioPayload> env;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final r = p.realized;
    if (r == null || env.sectionFailed('realized')) {
      return _failed(FinanceCopy.realizedFailed, onRetry);
    }
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FinanceCard(
          children: [
            FinanceMetric(
              label: FinanceCopy.total,
              caption: FinanceCopy.allHistory,
              value: ProfitLossText(pnl: r.total),
              valueStyle: text.titleMedium,
            ),
          ],
        ),
        financeGap,
        if (r.items.isEmpty)
          const SectionMessage(title: FinanceCopy.noRealized)
        else
          for (final e in r.items)
            FinanceEntry(
              title: '${e.symbol} · ${formatIsoDate(e.date)}',
              value: ProfitLossText(pnl: e.pnl),
              details: [
                if (e.quantity != null)
                  EntryDetail(
                    FinanceCopy.amount,
                    PrivateText(
                      visible: () => formatDecimal(e.quantity!),
                      hidden: Masked.quantity,
                    ),
                  ),
              ],
            ),
        if (r.truncated)
          Text(FinanceCopy.listTruncated, style: captionStyle(context)),
      ],
    );
  }
}

class _DiscussInChat extends StatelessWidget {
  const _DiscussInChat();

  @override
  Widget build(BuildContext context) => OutlinedButton(
    // Hanya membuka Chat (pola S08a): tanpa instruksi otomatis atau tulis data.
    onPressed: () => context.go(AppRoutes.chat),
    child: const Text(FinanceCopy.discussInChat),
  );
}
