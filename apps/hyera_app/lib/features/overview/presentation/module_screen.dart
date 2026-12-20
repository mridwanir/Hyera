import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../demo/sample_mode.dart';
import '../../demo/sample_screens.dart';
import '../../finance/presentation/finance_screen.dart';
import 'aurora_page.dart';
import 'soon_card.dart';

/// Empat modul di More yang belum punya sumber data.
enum AppModule {
  finance(
    AuroraCopy.finance,
    AuroraCopy.homeFinance,
    AuroraCopy.soonFinance,
    HyeraIcons.doc,
    openChat: true,
  ),
  knowledge(
    AuroraCopy.knowledge,
    AuroraCopy.knowledgeTitle,
    AuroraCopy.soonKnowledge,
    HyeraIcons.doc,
    openChat: true,
  ),
  goals(
    AuroraCopy.goals,
    AuroraCopy.goalsTitle,
    AuroraCopy.soonGoals,
    HyeraIcons.spark,
  ),
  history(
    AuroraCopy.history,
    AuroraCopy.historyTitle,
    AuroraCopy.soonHistory,
    HyeraIcons.history,
  );

  const AppModule(
    this.label,
    this.cardTitle,
    this.about,
    this.icon, {
    this.openChat = false,
  });

  /// Nama modul (sama di kedua bahasa).
  final String label;
  final String cardTitle;
  final String about;
  final HyeraIconData icon;
  final bool openChat;
}

class ModuleScreen extends ConsumerWidget {
  const ModuleScreen(this.module, {super.key});

  final AppModule module;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sample = ref.watch(sampleModeProvider);
    // Finance nyata (baca-saja). Mode contoh tetap memakai tampilan lama.
    if (module == AppModule.finance && !sample) return const FinanceScreen();
    return _page(context, ref, sample);
  }

  Widget _page(BuildContext context, WidgetRef ref, bool sample) => AuroraPage(
    title: module.label,
    detail: true,
    // Satu area berisi contoh **atau** penjelasan, tidak keduanya.
    children: sample
        ? [
            switch (module) {
              AppModule.finance => const SampleFinance(),
              AppModule.knowledge => const SampleKnowledge(),
              AppModule.goals => const SampleGoals(),
              AppModule.history => const SampleHistory(),
            },
            if (module == AppModule.finance) const _SamplePortfolioLink(),
          ]
        : [
            SoonCard(
              icon: module.icon,
              title: module.cardTitle,
              body: module.about,
              openChat: module.openChat,
            ),
            const SampleHint(),
          ],
  );
}

/// Mode contoh: membuka S08b dengan fixture sintetis (bukan data server).
/// Berdiri sendiri di luar kartu contoh supaya kartu tetap tidak berpindah
/// layar.
class _SamplePortfolioLink extends StatelessWidget {
  const _SamplePortfolioLink();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: SanctuarySpacing.sm),
    child: OutlinedButton(
      onPressed: () => context.push(AppRoutes.financePortfolio),
      child: const Text('Lihat detail portofolio contoh'),
    ),
  );
}
