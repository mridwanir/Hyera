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
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<_PortfolioTab>(
            showSelectedIcon: false,
            segments: [
              for (final t in _PortfolioTab.values)
                ButtonSegment(value: t, label: Text(t.label)),
            ],
            selected: {_tab},
            onSelectionChanged: (v) => setState(() => _tab = v.first),
          ),
        ),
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
    return FinanceCard(
      children: [
        Semantics(
          header: true,
          child: Text(FinanceCopy.portfolio, style: text.titleMedium),
        ),
        const SizedBox(height: SanctuarySpacing.xs),
        ValueHeadline(
          label: noneValued ? FinanceCopy.valueNow : valueLabel(p.coverage),
          value: noneValued ? null : t.valueNow,
        ),
        const SizedBox(height: SanctuarySpacing.xs),
        FinanceRow(FinanceCopy.costActive, PrivateMoney(t.costActive)),
        FinanceRow(FinanceCopy.unrealized, ProfitLossText(pnl: t.unrealized)),
        FinanceRow(
          '${FinanceCopy.realized} · ${FinanceCopy.allHistory}',
          ProfitLossText(pnl: t.realized),
        ),
        FinanceRow(
          '${FinanceCopy.dividends} · ${FinanceCopy.allHistory}',
          PrivateMoney(t.dividends),
        ),
        FinanceRow(
          FinanceCopy.totalReturn,
          ProfitLossText(pnl: t.totalReturn, style: text.titleSmall),
        ),
        const SizedBox(height: SanctuarySpacing.xxs),
        Text(priceTimeLine(env), style: text.bodySmall),
        ?notice,
      ],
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
  Widget build(BuildContext context) => FinanceCard(
    children: [
      FinanceRow(FinanceCopy.valueNow, PrivateMoney(totals.valueNow)),
      FinanceRow(FinanceCopy.costActive, PrivateMoney(totals.costActive)),
      FinanceRow(
        FinanceCopy.unrealized,
        ProfitLossText(pnl: totals.unrealized),
      ),
    ],
  );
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
    return Padding(
      padding: const EdgeInsets.only(bottom: SanctuarySpacing.xs),
      child: FinanceCard(
        children: [
          Text(s.symbol, style: Theme.of(context).textTheme.titleSmall),
          FinanceRow(
            FinanceCopy.lotsLeft,
            PrivateText(
              visible: () => '${formatDecimal(s.lots)} lot',
              hidden: Masked.lot,
            ),
          ),
          FinanceRow(FinanceCopy.avgBuy, PrivateMoney(s.avgPrice)),
          if (missing) ...[
            const FinanceRow(
              FinanceCopy.priceNow,
              Text(FinanceCopy.priceMissing),
            ),
            const Text(FinanceCopy.positionValueMissing),
          ] else ...[
            FinanceRow(FinanceCopy.priceNow, PrivateMoney(s.price)),
            FinanceRow(FinanceCopy.valueNow, PrivateMoney(s.value)),
            FinanceRow(
              FinanceCopy.profitLoss,
              ProfitLossText(pnl: s.pnl, pct: s.pnlPct),
            ),
          ],
        ],
      ),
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
        FinanceRow(
          FinanceCopy.fx,
          PrivateText(
            visible: () => 'Rp ${formatDecimal(rate)}',
            hidden: Masked.idr,
          ),
        ),
        Text(FinanceCopy.fxHelp, style: text.bodySmall),
        if (fx!.asOf != null)
          Text(formatDateTime(fx!.asOf!), style: text.bodySmall),
      ],
    );
  }
}

class _CryptoRow extends StatelessWidget {
  const _CryptoRow(this.c);

  final CryptoPosition c;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: SanctuarySpacing.xs),
    child: FinanceCard(
      children: [
        Text(c.symbol, style: Theme.of(context).textTheme.titleSmall),
        FinanceRow(
          FinanceCopy.coinsLeft,
          PrivateText(
            visible: () => '${formatDecimal(c.quantity)} koin',
            hidden: Masked.coin,
          ),
        ),
        FinanceRow(FinanceCopy.avgBuy, PrivateMoney(c.avgPriceUsd)),
        if (c.priceMissing) ...[
          const FinanceRow(
            FinanceCopy.priceNow,
            Text(FinanceCopy.priceMissing),
          ),
          const Text(FinanceCopy.positionValueMissing),
        ] else ...[
          FinanceRow(FinanceCopy.priceNow, PrivateMoney(c.priceUsd)),
          FinanceRow(FinanceCopy.valueNow, PrivateMoney(c.valueIdr)),
          FinanceRow(FinanceCopy.profitLoss, ProfitLossText(pct: c.pnlPct)),
        ],
      ],
    ),
  );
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
            FinanceRow(
              '${FinanceCopy.total} · ${FinanceCopy.allHistory}',
              PrivateMoney(d.total),
            ),
            for (final s in d.bySymbol)
              FinanceRow(s.symbol, PrivateMoney(s.total)),
          ],
        ),
        financeGap,
        if (d.items.isEmpty)
          const SectionMessage(title: FinanceCopy.noDividends)
        else
          for (final e in d.items)
            Padding(
              padding: const EdgeInsets.only(bottom: SanctuarySpacing.xs),
              child: FinanceCard(
                children: [
                  Text(
                    '${e.symbol} · ${formatIsoDate(e.date)}',
                    style: text.titleSmall,
                  ),
                  FinanceRow(
                    FinanceCopy.lotsLeft,
                    PrivateText(
                      visible: () => '${formatDecimal(e.lots)} lot',
                      hidden: Masked.lot,
                    ),
                  ),
                  FinanceRow(FinanceCopy.perShare, PrivateMoney(e.perShare)),
                  FinanceRow(FinanceCopy.total, PrivateMoney(e.total)),
                ],
              ),
            ),
        if (d.truncated) Text(FinanceCopy.listTruncated, style: text.bodySmall),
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
            FinanceRow(
              '${FinanceCopy.total} · ${FinanceCopy.allHistory}',
              ProfitLossText(pnl: r.total),
            ),
          ],
        ),
        financeGap,
        if (r.items.isEmpty)
          const SectionMessage(title: FinanceCopy.noRealized)
        else
          for (final e in r.items)
            Padding(
              padding: const EdgeInsets.only(bottom: SanctuarySpacing.xs),
              child: FinanceCard(
                children: [
                  Text(
                    '${e.symbol} · ${formatIsoDate(e.date)}',
                    style: text.titleSmall,
                  ),
                  if (e.quantity != null)
                    FinanceRow(
                      FinanceCopy.amount,
                      PrivateText(
                        visible: () => formatDecimal(e.quantity!),
                        hidden: Masked.quantity,
                      ),
                    ),
                  FinanceRow(
                    FinanceCopy.profitLoss,
                    ProfitLossText(pnl: e.pnl),
                  ),
                ],
              ),
            ),
        if (r.truncated) Text(FinanceCopy.listTruncated, style: text.bodySmall),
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
