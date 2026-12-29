import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/sanctuary_theme.dart';
import '../../../core/widgets/frosted_surface.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../../core/widgets/state_views.dart';
import '../../overview/presentation/aurora_page.dart';
import '../../overview/presentation/soon_card.dart';
import '../application/finance_controllers.dart';
import '../application/finance_privacy.dart';
import '../domain/decimal_format.dart';
import '../domain/finance_models.dart';
import 'finance_copy.dart';
import 'finance_widgets.dart';
import 'portfolio_widgets.dart';
import 'transaction_detail_sheet.dart';
import 'visual_scale.dart';

/// S08 Finance (baca-saja, data nyata). Tanpa capability `finance_read`
/// layar menampilkan "Finance belum aktif" (bukan data contoh).
class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    return me.when(
      loading: () => const AuroraPage(
        title: FinanceCopy.title,
        detail: true,
        children: [SectionSkeleton()],
      ),
      error: (e, _) => AuroraPage(
        title: FinanceCopy.title,
        detail: true,
        children: [
          ErrorView(
            message: e is ApiFailure ? e.safeMessage : 'Terjadi kesalahan.',
            onRetry: () => ref.invalidate(meProvider),
          ),
        ],
      ),
      data: (m) => m.capabilities.financeRead
          ? const FinanceBody()
          : const AuroraPage(
              title: FinanceCopy.title,
              detail: true,
              children: [
                SoonCard(
                  icon: HyeraIcons.doc,
                  title: FinanceCopy.notActiveTitle,
                  body: FinanceCopy.notActiveBody,
                  openChat: true,
                ),
              ],
            ),
    );
  }
}

class FinanceBody extends ConsumerStatefulWidget {
  const FinanceBody({super.key});

  @override
  ConsumerState<FinanceBody> createState() => _FinanceBodyState();
}

class _FinanceBodyState extends ConsumerState<FinanceBody> {
  final _transactionsKey = GlobalKey();

  Future<void> _refresh(FinancePeriod period) async {
    final outcomes = await Future.wait([
      ref.read(financeSummaryProvider(period).notifier).refresh(),
      ref.read(financePortfolioProvider.notifier).refresh(),
      ref.read(financeTransactionsProvider(period).notifier).refresh(),
    ]);
    if (!mounted) return;
    final message = switch (outcomes) {
      _ when outcomes.contains(RefreshOutcome.rateLimited) =>
        FinanceCopy.refreshRateLimited,
      _ when outcomes.contains(RefreshOutcome.failed) =>
        FinanceCopy.refreshFailed,
      _ when outcomes.contains(RefreshOutcome.updated) =>
        FinanceCopy.refreshUpdated,
      _ when outcomes.every((o) => o == RefreshOutcome.cached) =>
        FinanceCopy.refreshCached,
      _ => FinanceCopy.refreshLoaded,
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
    final period = ref.watch(financePeriodProvider);
    final summaryEnv = ref.watch(financeSummaryProvider(period)).data;
    final summaryCard =
        summaryEnv != null && summaryEnv.status != ReadStatus.empty;
    // Reload dari awal setelah 409: kembali ke awal bagian Transaksi.
    ref.listen(
      financeTransactionsProvider(period).select((s) => s.staleNotice),
      (_, next) {
        if (next != true) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final ctx = _transactionsKey.currentContext;
          if (ctx != null && ctx.mounted) {
            Scrollable.ensureVisible(ctx, duration: Duration.zero);
          }
        });
      },
    );
    return AuroraPage(
      title: FinanceCopy.title,
      detail: true,
      onRefresh: () => _refresh(period),
      children: [
        // Kontrol privasi ada di kartu Ringkasan; cadangan bila kartu tak ada.
        if (!summaryCard) const FinancePrivacyFallbackRow(),
        // Dapat digulir mendatar pada layar sempit atau teks 200%.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<FinancePeriod>(
            showSelectedIcon: false,
            segments: [
              for (final p in FinancePeriod.values)
                ButtonSegment(value: p, label: Text(p.label)),
            ],
            selected: {period},
            onSelectionChanged: (s) =>
                ref.read(financePeriodProvider.notifier).select(s.first),
          ),
        ),
        financeGap,
        _SummarySection(period: period),
        financeGap,
        _CategorySection(period: period),
        financeGap,
        const _PortfolioSection(),
        financeGap,
        KeyedSubtree(
          key: _transactionsKey,
          child: _TransactionsSection(period: period),
        ),
        financeGap,
        const _LogViaChat(),
      ],
    );
  }
}

// --- Ringkasan -------------------------------------------------------------

class _SummarySection extends ConsumerWidget {
  const _SummarySection({required this.period});

  final FinancePeriod period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(financeSummaryProvider(period));
    final env = s.data;
    if (env == null) {
      if (s.error == null) return const SectionSkeleton();
      return SectionMessage(
        title: FinanceCopy.summaryFailed,
        message: s.error!.safeMessage,
        onRetry: ref.read(financeSummaryProvider(period).notifier).load,
      );
    }
    final p = env.payload!;
    if (env.status == ReadStatus.empty) {
      return const SectionMessage(title: FinanceCopy.noSummary);
    }
    final text = Theme.of(context).textTheme;
    return FrostedSurface(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SanctuarySpacing.md,
          SanctuarySpacing.xxs,
          SanctuarySpacing.xxs,
          SanctuarySpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(FinanceCopy.summary, style: text.titleMedium),
                  ),
                ),
                const FinancePrivacyControl(),
              ],
            ),
            Text(
              '${formatIsoDate(p.from)} – ${formatIsoDate(p.to)}',
              style: captionStyle(context),
            ),
            const SizedBox(height: SanctuarySpacing.sm),
            // Satu angka utama: selisih. Pemasukan/pengeluaran sekunder.
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(FinanceCopy.net, style: captionStyle(context)),
                  PrivateMoney(p.net, style: text.headlineSmall),
                ],
              ),
            ),
            const SizedBox(height: SanctuarySpacing.sm),
            // Padding kanan sama dengan kartu kelompok S08b (sisi kanan kartu
            // dipakai tombol mata 48 dp).
            Padding(
              padding: const EdgeInsets.only(right: SanctuarySpacing.md),
              child: _IncomeExpense(summary: p),
            ),
            if (env.isPartial) const FinanceNotice.partial(),
          ],
        ),
      ),
    );
  }
}

/// V1: Pemasukan vs Pengeluaran dengan skala bersama (domain = nilai terbesar
/// dari dua nilai valid). Bila salah satu tidak valid, tidak ada perbandingan:
/// teks saja seperti sebelumnya. Tersamar: batang netral berpanjang tetap.
class _IncomeExpense extends ConsumerWidget {
  const _IncomeExpense({required this.summary});

  final SummaryPayload summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(financeHiddenProvider);
    final domain = hidden
        ? null
        : VisualDomain.maxOf([summary.income.amount, summary.expense.amount]);
    final income = VisualScale.ratio(summary.income.amount, domain);
    final expense = VisualScale.ratio(summary.expense.amount, domain);
    final comparable = hidden || (income != null && expense != null);
    if (!comparable) {
      return FinanceMetricGrid(
        children: [
          FinanceMetric(
            label: FinanceCopy.income,
            value: PrivateMoney(summary.income),
          ),
          FinanceMetric(
            label: FinanceCopy.expense,
            value: PrivateMoney(summary.expense),
          ),
        ],
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final second = SanctuaryTheme.of(context).chartSecondary;
    Widget bar(VisualRatio? r, Color c) =>
        hidden ? const RatioBar.placeholder() : RatioBar(ratio: r, color: c);
    return Column(
      children: [
        BarredRow(
          label: FinanceCopy.income,
          value: PrivateMoney(summary.income),
          bar: bar(income, scheme.primary),
        ),
        const SizedBox(height: SanctuarySpacing.xs),
        BarredRow(
          label: FinanceCopy.expense,
          value: PrivateMoney(summary.expense),
          bar: bar(expense, second),
        ),
      ],
    );
  }
}

// --- Per kategori ----------------------------------------------------------

class _CategorySection extends ConsumerWidget {
  const _CategorySection({required this.period});

  final FinancePeriod period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(financeSummaryProvider(period)).data;
    final p = env?.payload;
    if (p == null || env!.status == ReadStatus.empty || p.byCategory.isEmpty) {
      return const SizedBox.shrink();
    }
    // V2: urutan kategori = urutan server (tidak disortir ulang). Domain =
    // pengeluaran valid terbesar; batang tidak harus menurun.
    final domain = VisualDomain.maxOf([
      for (final c in p.byCategory) c.expense.amount,
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FinanceSectionTitle(FinanceCopy.byCategory),
        FinanceCard(
          children: [
            for (final c in p.byCategory) _CategoryRow(c, domain: domain),
          ],
        ),
      ],
    );
  }
}

/// Baris kategori. Batang memakai `expense` saja; kategori tanpa pengeluaran
/// (nol) atau dengan nilai tidak valid tidak diberi batang.
class _CategoryRow extends ConsumerWidget {
  const _CategoryRow(this.category, {required this.domain});

  final CategoryTotal category;
  final VisualDomain? domain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(financeHiddenProvider);
    final inc = DecimalText.tryParse(category.income.amount);
    final exp = DecimalText.tryParse(category.expense.amount);
    final showIncome = inc != null && !inc.isZero;
    final showExpense = (exp != null && !exp.isZero) || !showIncome;
    final hasExpense = exp != null && !exp.isNegative && !exp.isZero;
    final ratio = hidden || !hasExpense
        ? null
        : VisualScale.ratio(category.expense.amount, domain);
    final showBar = hasExpense && (hidden || ratio != null);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(category.name, style: Theme.of(context).textTheme.titleSmall),
          if (showIncome)
            FinanceRow(FinanceCopy.income, PrivateMoney(category.income)),
          if (showExpense)
            FinanceRow(FinanceCopy.expense, PrivateMoney(category.expense)),
          if (showBar)
            Padding(
              padding: const EdgeInsets.only(top: SanctuarySpacing.xxs),
              child: hidden
                  ? const RatioBar.placeholder(size: BarSize.category)
                  : RatioBar(
                      ratio: ratio,
                      color: SanctuaryTheme.of(context).chartSecondary,
                      size: BarSize.category,
                    ),
            ),
        ],
      ),
    );
  }
}

// --- Portofolio ------------------------------------------------------------

class _PortfolioSection extends ConsumerWidget {
  const _PortfolioSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(financePortfolioProvider);
    final env = s.data;
    if (env == null) {
      if (s.error == null) return const SectionSkeleton();
      return SectionMessage(
        title: FinanceCopy.portfolioFailed,
        message: s.error!.safeMessage,
        onRetry: ref.read(financePortfolioProvider.notifier).load,
      );
    }
    if (env.status == ReadStatus.empty) {
      return const SectionMessage(title: FinanceCopy.noPortfolio);
    }
    return PortfolioSummaryCard(env: env);
  }
}

// --- Transaksi -------------------------------------------------------------

class _TransactionsSection extends ConsumerWidget {
  const _TransactionsSection({required this.period});

  final FinancePeriod period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = financeTransactionsProvider(period);
    final s = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    final text = Theme.of(context).textTheme;
    Widget body;
    if (s.first == null) {
      body = s.error == null
          ? const SectionSkeleton()
          : SectionMessage(
              title: FinanceCopy.transactionsFailed,
              message: s.error!.safeMessage,
              onRetry: notifier.load,
            );
    } else if (s.first!.status == ReadStatus.empty && s.items.isEmpty) {
      body = const SectionMessage(title: FinanceCopy.noTransactions);
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final t in s.items) TransactionRow(t),
          if (s.first!.isPartial) const FinanceNotice.partial(),
          const SizedBox(height: SanctuarySpacing.xs),
          if (s.reloadingStale)
            Text(FinanceCopy.staleReloading, style: text.bodySmall)
          else if (s.staleNotice == false)
            _InlineRetry(FinanceCopy.staleFailed, onRetry: notifier.load)
          else ...[
            if (s.staleNotice == true)
              Text(FinanceCopy.staleReloaded, style: text.bodySmall),
            if (s.loadingMore)
              Text(FinanceCopy.loadingMore, style: text.bodySmall)
            else if (s.moreFailed)
              _InlineRetry(FinanceCopy.moreFailed, onRetry: notifier.loadMore)
            else if (s.nextCursor != null)
              OutlinedButton(
                onPressed: notifier.loadMore,
                child: const Text(FinanceCopy.loadMore),
              )
            else if (s.items.isNotEmpty)
              Text(FinanceCopy.allShown, style: text.bodySmall),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [const FinanceSectionTitle(FinanceCopy.transactions), body],
    );
  }
}

class _InlineRetry extends StatelessWidget {
  const _InlineRetry(this.message, {required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Row(
      children: [
        Expanded(
          child: Text(message, style: Theme.of(context).textTheme.bodySmall),
        ),
        TextButton(onPressed: onRetry, child: const Text(FinanceCopy.retry)),
      ],
    ),
  );
}

/// Baris transaksi baca-saja. Mengetuk membuka detail (S08a) bila `ref` ada.
class TransactionRow extends StatelessWidget {
  const TransactionRow(this.transaction, {super.key});

  final FinanceTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final text = Theme.of(context).textTheme;
    final typeLabel = t.type == TransactionType.income
        ? FinanceCopy.incomeType
        : FinanceCopy.expenseType;
    final title = t.description ?? t.category ?? typeLabel;
    final sub = [?t.category, formatIsoShort(t.date)].join(' · ');
    final ref = t.ref;
    return Padding(
      padding: const EdgeInsets.only(bottom: SanctuarySpacing.xs),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(SanctuaryRadius.card),
          onTap: ref == null ? null : () => showTransactionDetail(context, ref),
          child: Padding(
            padding: const EdgeInsets.all(SanctuarySpacing.sm),
            child: MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text.titleSmall),
                        Text(sub, style: captionStyle(context)),
                      ],
                    ),
                  ),
                  const SizedBox(width: SanctuarySpacing.xs),
                  Expanded(
                    flex: 4,
                    child: Align(
                      alignment: Alignment.topRight,
                      child: TransactionAmountText(
                        t.amount,
                        t.type,
                        style: text.bodyMedium,
                        textAlign: TextAlign.end,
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
  }
}

class _LogViaChat extends StatelessWidget {
  const _LogViaChat();

  @override
  Widget build(BuildContext context) => OutlinedButton(
    // Hanya membuka Chat: tanpa draf, tanpa instruksi otomatis.
    onPressed: () => context.go(AppRoutes.chat),
    child: const Text(FinanceCopy.logViaChat),
  );
}
