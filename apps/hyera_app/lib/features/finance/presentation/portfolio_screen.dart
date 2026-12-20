import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/aurora_effects.dart';
import '../../overview/presentation/aurora_page.dart';
import '../application/finance_controllers.dart';
import '../domain/decimal_format.dart';
import '../domain/finance_models.dart';
import 'finance_copy.dart';
import 'finance_widgets.dart';
import 'portfolio_widgets.dart';

enum _PortfolioTab {
  total(FinanceCopy.totalTab),
  crypto(FinanceCopy.crypto),
  stocks(FinanceCopy.stocks),
  dividends(FinanceCopy.dividends),
  realized(FinanceCopy.realized);

  const _PortfolioTab(this.label);

  final String label;
}

/// S08b Detail Portofolio: carousel kartu ringkasan (Total · Kripto · Saham ·
/// Dividen · Terealisasi) + indikator titik; daftar kelompok terpilih di bawah.
/// Privasi dibagi dengan S08; berpindah layar atau kartu tidak mengubahnya.
class PortfolioScreen extends ConsumerStatefulWidget {
  const PortfolioScreen({super.key});

  @override
  ConsumerState<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends ConsumerState<PortfolioScreen> {
  var _index = 0;
  final _controller = PageController(viewportFraction: _viewport);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int i) {
    if (i < 0 || i >= _PortfolioTab.values.length) return;
    final reduce =
        MediaQuery.disableAnimationsOf(context) ||
        ref.read(reduceEffectsProvider);
    if (reduce) {
      _controller.jumpToPage(i);
    } else {
      _controller.animateToPage(
        i,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }
  }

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
        const FinancePrivacyFallbackRow(),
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
      content = const [
        FinancePrivacyFallbackRow(),
        SectionMessage(title: FinanceCopy.noPortfolio),
      ];
    } else {
      content = [
        _GroupCarousel(
          env: env,
          controller: _controller,
          onPageChanged: (i) => setState(() => _index = i),
          onGoTo: _goTo,
        ),
        _Dots(index: _index, onGoTo: _goTo),
        financeGap,
        _TabContent(tab: _PortfolioTab.values[_index], env: env),
        financeGap,
        const _DiscussInChat(),
      ];
    }
    return AuroraPage(
      title: FinanceCopy.portfolioDetail,
      detail: true,
      onRefresh: _refresh,
      children: content,
    );
  }
}

// --- Carousel kartu ringkasan -----------------------------------------------

const _viewport = 0.9;

/// Isi ringkasan satu kelompok (tanpa judul). Gagal/tak tersedia → "Belum
/// tersedia"; rincian gagal + Coba lagi ada di bawah carousel.
List<Widget> _cardBody(
  BuildContext context,
  _PortfolioTab group,
  ReadEnvelope<PortfolioPayload> env,
) {
  final p = env.payload!;
  final text = Theme.of(context).textTheme;
  final head = text.headlineSmall;
  Widget unavailable() =>
      Text(FinanceCopy.unavailable, style: text.titleMedium);
  switch (group) {
    case _PortfolioTab.total:
      final t = p.total;
      final noneValued = p.coverage.total > 0 && p.coverage.valued == 0;
      final scheme = Theme.of(context).colorScheme;
      return [
        ValueHeadline(
          label: noneValued ? FinanceCopy.valueNow : valueLabel(p.coverage),
          value: noneValued ? null : t.valueNow,
        ),
        const SizedBox(height: SanctuarySpacing.sm),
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
        ?portfolioNotice(env),
      ];
    case _PortfolioTab.crypto:
    case _PortfolioTab.stocks:
      final crypto = group == _PortfolioTab.crypto;
      final failed =
          (crypto ? p.cryptoPositions : p.stockPositions) == null ||
          env.sectionFailed(crypto ? 'crypto' : 'stocks');
      if (failed) return [unavailable()];
      final totals = crypto ? p.crypto : p.stocks;
      return [
        FinanceMetric(
          label: FinanceCopy.valueNow,
          value: PrivateMoney(totals.valueNow),
          valueStyle: head,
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
      ];
    case _PortfolioTab.dividends:
      final d = p.dividends;
      if (d == null || env.sectionFailed('dividends')) return [unavailable()];
      return [
        FinanceMetric(
          label: FinanceCopy.total,
          caption: FinanceCopy.allHistory,
          value: PrivateMoney(d.total),
          valueStyle: head,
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
      ];
    case _PortfolioTab.realized:
      final r = p.realized;
      if (r == null || env.sectionFailed('realized')) return [unavailable()];
      return [
        FinanceMetric(
          label: FinanceCopy.total,
          caption: FinanceCopy.allHistory,
          value: ProfitLossText(pnl: r.total),
          valueStyle: head,
        ),
      ];
  }
}

/// Satu kartu kelompok: judul kiri atas, ikon mata kanan atas (status global).
class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group, required this.env});

  final _PortfolioTab group;
  final ReadEnvelope<PortfolioPayload> env;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        SanctuarySpacing.md,
        SanctuarySpacing.xxs,
        SanctuarySpacing.xxs,
        SanctuarySpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    group.label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              const FinancePrivacyControl(),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: SanctuarySpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _cardBody(context, group, env),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Carousel kartu (PageView, viewportFraction 0.9 agar tepi kartu berikutnya
/// terlihat). Tinggi seragam = kartu tertinggi, diukur dari salinan di luar
/// layar (Offstage) sehingga stabil di teks besar dan tidak terpotong. Pindah
/// kartu tidak memicu request: semua dari satu respons portfolio.
class _GroupCarousel extends StatefulWidget {
  const _GroupCarousel({
    required this.env,
    required this.controller,
    required this.onPageChanged,
    required this.onGoTo,
  });

  final ReadEnvelope<PortfolioPayload> env;
  final PageController controller;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onGoTo;

  @override
  State<_GroupCarousel> createState() => _GroupCarouselState();
}

class _GroupCarouselState extends State<_GroupCarousel> {
  final _keys = [for (final _ in _PortfolioTab.values) GlobalKey()];

  /// Cache tinggi isi tiap kartu (diukur dari salinan offstage; diukur ulang
  /// tiap frame bila data/teks/lebar berubah).
  List<num> _heights = const [];

  void _measure() {
    if (!mounted) return;
    final next = [
      for (final k in _keys)
        switch (k.currentContext?.findRenderObject()) {
          final RenderBox b when b.hasSize => b.size.height,
          _ => 0,
        },
    ];
    var changed = next.length != _heights.length;
    for (var i = 0; !changed && i < next.length; i++) {
      changed = (next[i] - _heights[i]).abs() > 0.5;
    }
    if (changed) setState(() => _heights = next);
  }

  /// Tinggi viewport = tinggi kartu aktif; di antara dua kartu berinterpolasi
  /// mengikuti progres halaman (tanpa lompatan konten di bawahnya).
  num _heightFor(num page) {
    if (_heights.isEmpty || _heights.every((h) => h == 0)) return 260;
    final last = _heights.length - 1;
    final p = page.clamp(0, last);
    final i = p.floor();
    final j = (i + 1).clamp(0, last);
    return _heights[i] + (_heights[j] - _heights[i]) * (p - i);
  }

  num _page() {
    final c = widget.controller;
    if (c.hasClients && c.position.hasContentDimensions) {
      return c.page ?? c.initialPage;
    }
    return c.initialPage;
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    const groups = _PortfolioTab.values;
    return LayoutBuilder(
      builder: (context, c) {
        final pageWidth = c.maxWidth * _viewport - 2 * _pageGap;
        return Column(
          children: [
            // Salinan pengukur: terlaid-out tapi tidak digambar/terbaca.
            Offstage(
              child: Column(
                children: [
                  for (var i = 0; i < groups.length; i++)
                    SizedBox(
                      key: _keys[i],
                      width: pageWidth,
                      child: _GroupCard(group: groups[i], env: widget.env),
                    ),
                ],
              ),
            ),
            AnimatedBuilder(
              animation: widget.controller,
              builder: (context, child) => SizedBox(
                height: _heightFor(_page()).toDouble(),
                child: child,
              ),
              child: PageView.builder(
                controller: widget.controller,
                itemCount: groups.length,
                onPageChanged: widget.onPageChanged,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: _pageGap),
                  child: Semantics(
                    container: true,
                    explicitChildNodes: true,
                    label: FinanceCopy.cardOf(
                      groups[i].label,
                      i + 1,
                      groups.length,
                    ),
                    customSemanticsActions: {
                      if (i < groups.length - 1)
                        const CustomSemanticsAction(
                          label: FinanceCopy.nextCard,
                        ): () =>
                            widget.onGoTo(i + 1),
                      if (i > 0)
                        const CustomSemanticsAction(
                          label: FinanceCopy.previousCard,
                        ): () =>
                            widget.onGoTo(i - 1),
                    },
                    // Tak digulir; tinggi viewport mengikuti kartu aktif, kartu
                    // tetangga yang lebih tinggi terpotong rapi di bawah.
                    child: SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      child: _GroupCard(group: groups[i], env: widget.env),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

const _pageGap = 6.0;

/// Indikator titik (tanpa teks). Titik aktif lebih lebar + warna primer; tiap
/// titik dapat diketuk (area sentuh 48 dp).
class _Dots extends StatelessWidget {
  const _Dots({required this.index, required this.onGoTo});

  final int index;
  final ValueChanged<int> onGoTo;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < _PortfolioTab.values.length; i++)
          Semantics(
            button: true,
            selected: i == index,
            label: FinanceCopy.openCard(_PortfolioTab.values[i].label),
            excludeSemantics: true,
            onTap: () => onGoTo(i),
            child: InkResponse(
              key: ValueKey('finance-dot-$i'),
              onTap: () => onGoTo(i),
              radius: 24,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: i == index ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == index
                          ? scheme.primary
                          : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
          ),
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
      _PortfolioTab.total => const SizedBox.shrink(),
      _PortfolioTab.stocks => _StocksTab(p: p, env: env, onRetry: retry),
      _PortfolioTab.crypto => _CryptoTab(p: p, env: env, onRetry: retry),
      _PortfolioTab.dividends => _DividendsTab(p: p, env: env, onRetry: retry),
      _PortfolioTab.realized => _RealizedTab(p: p, env: env, onRetry: retry),
    };
  }
}

Widget _failed(String title, VoidCallback onRetry) =>
    SectionMessage(title: title, onRetry: onRetry);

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
        if (fx!.asOf != null)
          Text(formatShortDateTime(fx!.asOf!), style: captionStyle(context)),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
