import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../demo/sample_mode.dart';
import '../../demo/sample_screens.dart';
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
  Widget build(BuildContext context, WidgetRef ref) => AuroraPage(
    title: module.label,
    detail: true,
    // Satu area berisi contoh **atau** penjelasan, tidak keduanya.
    children: ref.watch(sampleModeProvider)
        ? [
            switch (module) {
              AppModule.finance => const SampleFinance(),
              AppModule.knowledge => const SampleKnowledge(),
              AppModule.goals => const SampleGoals(),
              AppModule.history => const SampleHistory(),
            },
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
