import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/backend/models.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../../core/widgets/hyera_persona.dart';
import '../../../core/widgets/nav_keys.dart';
import '../../chat/presentation/chat_controller.dart';
import '../../chat/presentation/chat_draft.dart';
import '../../demo/sample_copy.dart';
import '../../demo/sample_mode.dart';
import '../../demo/sample_screens.dart';
import '../../demo/sample_widgets.dart';
import '../../overview/presentation/soon_card.dart';
import 'home_finance_card.dart';
import 'home_screen.dart';

/// S03 Home `app-design-v2.0`, varian produksi: tanpa data konteks, kartu
/// "Segera hadir" yang jujur dan kotak tulis yang berbagi draf dengan Chat.
class AuroraHomeScreen extends ConsumerWidget {
  const AuroraHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final mode = ref.watch(appConfigProvider).repositoryMode;
    final me = ref.watch(meProvider).value;
    final hour = ref.watch(homeClockProvider)().hour;
    final greeting = greetingForHour(hour);
    final sample = ref.watch(sampleModeProvider)
        ? SampleHomeState.forHour(hour)
        : null;
    final name = me?.displayName;
    final hasReply = ref.watch(chatReplyTargetProvider) != null;
    final short = MediaQuery.sizeOf(context).height < 700;
    const gap = SizedBox(height: SanctuarySpacing.sm);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SampleBanner(),
            Expanded(
              child: ContentWidth(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    SanctuarySpacing.screen,
                    SanctuarySpacing.md,
                    SanctuarySpacing.screen,
                    SanctuarySpacing.lg,
                  ),
                  children: [
                    const _HomeHeader(),
                    const SizedBox(height: SanctuarySpacing.md),
                    Semantics(
                      header: true,
                      child: Text(
                        name == null || name.isEmpty
                            ? greeting
                            : '$greeting, $name',
                        style: textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(height: SanctuarySpacing.xxs),
                    Text(
                      sample?.subtitle ?? AuroraCopy.homeOneThing,
                      style: textTheme.bodyLarge,
                    ),
                    SizedBox(
                      height: short
                          ? SanctuarySizes.heroMin
                          : SanctuarySizes.heroRegion,
                      child: Center(
                        child: HyeraPersona.hero(
                          size: short
                              ? SanctuarySizes.heroMin
                              : SanctuarySizes.heroPreferred,
                        ),
                      ),
                    ),
                    gap,
                    if (sample == null)
                      const _Cards()
                    else ...[
                      SampleHomeCards(state: sample),
                      gap,
                      // Mode contoh: angka fiktif dari fixture lokal.
                      const HomeFinanceCard(fullWidth: true),
                    ],
                    gap,
                    if (hasReply) ...[
                      Text(AuroraCopy.homePending, style: textTheme.titleSmall),
                      gap,
                    ],
                    _HomeComposer(capabilities: me?.capabilities),
                    gap,
                    const ServiceStatusCard(),
                    if (mode == RepositoryMode.mock) ...[
                      gap,
                      const DemoModeCard(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu utama + dua kartu ringkas. Belum ada sumber data.
class _Cards extends StatelessWidget {
  const _Cards();

  @override
  Widget build(BuildContext context) {
    const flow = SoonCard(
      icon: HyeraIcons.spark,
      title: AuroraCopy.homeFlowTitle,
      body: AuroraCopy.soonFlow,
      openChat: true,
    );
    const planner = SoonCard(
      icon: HyeraIcons.planner,
      title: AuroraCopy.planner,
      body: AuroraCopy.soonPlannerShort,
    );
    // Capability `finance_read` mati → kartu kembali ke "Segera hadir".
    const finance = HomeFinanceCard();
    // Setengah lebar; satu kolom bila sempit atau teks besar.
    final narrow =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(10) > 13;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        flow,
        const SizedBox(height: SanctuarySpacing.sm),
        if (narrow) ...[
          planner,
          const SizedBox(height: SanctuarySpacing.sm),
          finance,
        ] else
          const IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: planner),
                SizedBox(width: SanctuarySpacing.sm),
                Expanded(child: finance),
              ],
            ),
          ),
        const SampleHint(),
      ],
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      // Di atas gradient: warna `text`.
      HyeraIcon(
        HyeraIcons.spark,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      const SizedBox(width: SanctuarySpacing.xs),
      Text(AuroraCopy.hyera, style: Theme.of(context).textTheme.titleLarge),
    ],
  );
}

/// Menulis di draf yang sama dengan Chat. → hanya membuka Chat; tidak
/// mengirim.
class _HomeComposer extends ConsumerWidget {
  const _HomeComposer({required this.capabilities});

  final Capabilities? capabilities;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(chatDraftProvider);
    final caps = capabilities;
    if (caps == null) return const SizedBox.shrink();
    if (!caps.textChat) return const ChatUnavailableCard();
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SanctuaryRadius.composer),
        side: BorderSide(color: scheme.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SanctuarySpacing.md,
          SanctuarySpacing.xxs,
          SanctuarySpacing.xxs,
          SanctuarySpacing.xxs,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: draft,
                minLines: 1,
                maxLines: 4,
                maxLength: maxMessageLength,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  hintText: AuroraCopy.homeHint,
                  counterText: '',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    vertical: SanctuarySpacing.sm,
                  ),
                ),
              ),
            ),
            IconButton.filled(
              key: NavKeys.homeContinue,
              tooltip: AuroraCopy.homeContinue,
              icon: const HyeraIcon(HyeraIcons.send),
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                context.go(AppRoutes.chat);
              },
            ),
          ],
        ),
      ),
    );
  }
}
