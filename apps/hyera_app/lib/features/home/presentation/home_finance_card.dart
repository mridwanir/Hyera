import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/sanctuary_theme.dart';
import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/frosted_surface.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../demo/sample_mode.dart';
import '../../demo/sample_widgets.dart';
import '../../finance/application/finance_controllers.dart';
import '../../finance/domain/decimal_format.dart';
import '../../finance/domain/finance_models.dart';
import '../../finance/presentation/finance_copy.dart';
import '../../finance/presentation/finance_widgets.dart';
import '../../finance/presentation/visual_scale.dart';
import '../../overview/presentation/soon_card.dart';
import '../application/home_finance_controllers.dart';
import '../application/home_finance_privacy.dart';

/// Kartu ringkas "Keuangan" di Home (VD-B37, `app-v0.4.1`).
///
/// - Tanpa capability `finance_read` (dan bukan Mode contoh): `SoonCard`.
/// - Saat Home tampil **tidak ada request**; angka tersamar. Ketuk mata
///   memuat selisih bulan ini dan portofolio, paralel dan mandiri.
/// - App tidak menghitung: angka dari server apa adanya. Tanda dan warna
///   hanya muncul saat angka terlihat.
class HomeFinanceCard extends ConsumerWidget {
  const HomeFinanceCard({super.key, this.fullWidth = false});

  /// `true` bila kartu menempati satu baris penuh (Mode contoh).
  final bool fullWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sample = ref.watch(sampleModeProvider);
    final live = ref.watch(
      meProvider.select((m) => m.value?.capabilities.financeRead ?? false),
    );
    if (!sample && !live) {
      return const SoonCard(
        icon: HyeraIcons.doc,
        title: AuroraCopy.homeFinance,
        body: AuroraCopy.soonFinanceShort,
      );
    }
    return _LiveCard(sample: sample, fullWidth: fullWidth);
  }
}

/// Satu baris, mengecil bila tak muat; tidak pernah pecah di tengah kata/angka.
class _OneLine extends StatelessWidget {
  const _OneLine({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: child,
  );
}

class _LiveCard extends ConsumerWidget {
  const _LiveCard({required this.sample, required this.fullWidth});

  final bool sample;
  final bool fullWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hidden = ref.watch(homeFinanceHiddenProvider);
    final summary = ref.watch(homeFinanceSummaryProvider);
    final portfolio = ref.watch(homeFinancePortfolioProvider);
    final summaryNotifier = ref.read(homeFinanceSummaryProvider.notifier);
    final portfolioNotifier = ref.read(homeFinancePortfolioProvider.notifier);

    void toggle() {
      final eye = ref.read(homeFinanceHiddenProvider.notifier);
      if (ref.read(homeFinanceHiddenProvider)) {
        eye.reveal();
        // Dua query mandiri dan paralel; cache bersama bila masih valid.
        summaryNotifier.reveal();
        portfolioNotifier.reveal();
      } else {
        eye.conceal();
      }
    }

    // Sama dengan aturan satu kolom di Home (lebar < 360 atau teks besar).
    final showIcon =
        fullWidth ||
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(10) > 13;
    final eyeLabel = hidden ? FinanceCopy.show : FinanceCopy.hide;
    return FrostedSurface(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(SanctuaryRadius.card),
          onTap: () => context.push(AppRoutes.finance),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              SanctuarySpacing.md,
              SanctuarySpacing.md,
              SanctuarySpacing.xxs,
              SanctuarySpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Ikon dokumen hanya di tata letak satu kolom/lebar penuh; di kartu
                // setengah lebar judul + mata 48 dp perlu semua ruang.
                Builder(
                  builder: (context) => Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (showIcon) ...[
                        HyeraIcon(
                          HyeraIcons.doc,
                          size: 20,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: SanctuarySpacing.xs),
                      ],
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: _OneLine(
                            child: Text(
                              AuroraCopy.homeFinance,
                              maxLines: 1,
                              softWrap: false,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ),
                      ),
                      Semantics(
                        container: true,
                        button: true,
                        label: eyeLabel,
                        onTap: toggle,
                        excludeSemantics: true,
                        child: IconButton(
                          onPressed: toggle,
                          tooltip: eyeLabel,
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          icon: Icon(
                            hidden
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (sample) ...[
                  const SizedBox(height: SanctuarySpacing.xxs),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: SampleTag(),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.only(right: SanctuarySpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: SanctuarySpacing.xs),
                      Text(
                        FinanceCopy.homeNet,
                        style: theme.textTheme.bodySmall,
                      ),
                      _NetValue(
                        hidden: hidden,
                        state: summary,
                        onRetry: summaryNotifier.reveal,
                      ),
                      // V6: Masuk/Keluar dari ringkasan yang sama (tanpa
                      // request tambahan). Nominal hanya di tata letak lebar
                      // penuh/satu kolom/teks besar/Mode contoh.
                      _FlowBars(
                        hidden: hidden,
                        state: summary,
                        withAmounts: showIcon,
                      ),
                      const SizedBox(height: SanctuarySpacing.xs),
                      Text(
                        FinanceCopy.homePortfolio,
                        style: theme.textTheme.bodySmall,
                      ),
                      _PortfolioValue(
                        hidden: hidden,
                        state: portfolio,
                        onRetry: portfolioNotifier.reveal,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Penanda tersamar tetap: tidak menurunkan panjang, tanda, atau warna dari
/// data.
class _Mask extends ConsumerWidget {
  const _Mask({required this.label, this.style});

  final String label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _OneLine(
    child: PrivateText(
      visible: () => '',
      hidden: Masked.idr,
      style: style,
      semanticsPrefix: label,
      hiddenState: homeFinanceHiddenProvider,
    ),
  );
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: FinanceCopy.loading,
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: SanctuarySpacing.xxs),
      child: SizedBox(
        key: const ValueKey('home-finance-skeleton'),
        width: 96,
        height: 20,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(SanctuaryRadius.small),
          ),
        ),
      ),
    ),
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${FinanceCopy.homeFailed}. ${FinanceCopy.retry}',
    excludeSemantics: true,
    onTap: onRetry,
    child: InkWell(
      onTap: onRetry,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '${FinanceCopy.homeFailed} · ${FinanceCopy.retry}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    ),
  );
}

class _PartialMark extends StatelessWidget {
  const _PartialMark();

  @override
  Widget build(BuildContext context) => Semantics(
    label: FinanceCopy.partialTitle,
    child: const Padding(
      padding: EdgeInsets.only(left: SanctuarySpacing.xxs),
      child: Icon(Icons.info_outline, size: 16),
    ),
  );
}

class _NetValue extends StatelessWidget {
  const _NetValue({
    required this.hidden,
    required this.state,
    required this.onRetry,
  });

  final bool hidden;
  final ReadState<SummaryPayload> state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleLarge;
    if (hidden) return _Mask(label: FinanceCopy.homeNet, style: style);
    final env = state.data;
    if (env == null) {
      return state.error != null
          ? _Failed(onRetry: onRetry)
          : const _Skeleton();
    }
    final payload = env.payload;
    if (env.status == ReadStatus.empty || payload == null) {
      return Text(
        FinanceCopy.homeEmpty,
        style: Theme.of(context).textTheme.bodyMedium,
      );
    }
    return Row(
      children: [
        Flexible(
          child: _OneLine(
            child: ProfitLossText(
              pnl: payload.net,
              style: style,
              hiddenState: homeFinanceHiddenProvider,
            ),
          ),
        ),
        if (env.isPartial) const _PartialMark(),
      ],
    );
  }
}

/// V6: dua mini-batang Masuk/Keluar (5–7 dp). Tersamar: batang netral
/// berpanjang tetap. Data tidak ada, gagal, kosong, atau salah satu nilai
/// tidak valid: tidak ada batang (tidak pernah digambar sebagai nol).
class _FlowBars extends StatelessWidget {
  const _FlowBars({
    required this.hidden,
    required this.state,
    required this.withAmounts,
  });

  final bool hidden;
  final ReadState<SummaryPayload> state;
  final bool withAmounts;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final second = SanctuaryTheme.of(context).chartSecondary;
    final payload = state.data?.payload;
    final empty = state.data?.status == ReadStatus.empty;
    SummaryPayload? p;
    VisualRatio? inRatio;
    VisualRatio? outRatio;
    if (!hidden) {
      if (payload == null || empty) return const SizedBox.shrink();
      p = payload;
      final domain = VisualDomain.maxOf([p.income.amount, p.expense.amount]);
      inRatio = VisualScale.ratio(p.income.amount, domain);
      outRatio = VisualScale.ratio(p.expense.amount, domain);
      if (inRatio == null || outRatio == null) return const SizedBox.shrink();
    }
    Widget bar(VisualRatio? r, Color c) => hidden
        ? const RatioBar.placeholder(size: BarSize.mini)
        : RatioBar(ratio: r, color: c, size: BarSize.mini);
    return Padding(
      padding: const EdgeInsets.only(top: SanctuarySpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FlowRow(
            label: FinanceCopy.flowIn,
            money: p?.income,
            hidden: hidden,
            withAmount: withAmounts,
            bar: bar(inRatio, scheme.primary),
          ),
          const SizedBox(height: SanctuarySpacing.xs),
          _FlowRow(
            label: FinanceCopy.flowOut,
            money: p?.expense,
            hidden: hidden,
            withAmount: withAmounts,
            bar: bar(outRatio, second),
          ),
        ],
      ),
    );
  }
}

class _FlowRow extends StatelessWidget {
  const _FlowRow({
    required this.label,
    required this.money,
    required this.hidden,
    required this.withAmount,
    required this.bar,
  });

  final String label;
  final Money? money;
  final bool hidden;
  final bool withAmount;
  final Widget bar;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    final m = money;
    // Pembaca layar selalu mendapat nominal server saat terlihat, juga di
    // kartu setengah lebar yang tidak menampilkan nominal.
    final spoken = hidden || m == null
        ? '$label: ${FinanceCopy.hiddenValue}'
        : '$label: ${formatAmount(m.amount, m.currency)}';
    return Semantics(
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _OneLine(child: Text(label, style: style)),
              ),
              // Tersamar: hanya label dan batang netral; nominal tidak diganti
              // topeng agar kartu tidak menambah 'Rp ••••' baru.
              if (withAmount && !hidden) ...[
                const SizedBox(width: SanctuarySpacing.xs),
                Flexible(
                  child: _OneLine(
                    child: PrivateMoney(
                      m,
                      style: style,
                      hiddenState: homeFinanceHiddenProvider,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: SanctuarySpacing.xxs),
          bar,
        ],
      ),
    );
  }
}

class _PortfolioValue extends StatelessWidget {
  const _PortfolioValue({
    required this.hidden,
    required this.state,
    required this.onRetry,
  });

  final bool hidden;
  final ReadState<PortfolioPayload> state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium;
    if (hidden) return _Mask(label: FinanceCopy.homePortfolio, style: style);
    final env = state.data;
    if (env == null) {
      return state.error != null
          ? _Failed(onRetry: onRetry)
          : const _Skeleton();
    }
    final p = env.payload;
    // Aturan headline sama dengan S08b: tak ada yang bernilai → tak tersedia.
    final noneValued =
        p != null && p.coverage.total > 0 && p.coverage.valued == 0;
    return Row(
      children: [
        Flexible(
          child: _OneLine(
            child: PrivateMoney(
              p == null || noneValued ? null : p.total.valueNow,
              style: style,
              hiddenState: homeFinanceHiddenProvider,
            ),
          ),
        ),
        if (env.isPartial) const _PartialMark(),
      ],
    );
  }
}
