import 'package:flutter/material.dart';

import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/hyera_icons.dart';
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

class ModuleScreen extends StatelessWidget {
  const ModuleScreen(this.module, {super.key});

  final AppModule module;

  @override
  Widget build(BuildContext context) => AuroraPage(
    title: module.label,
    detail: true,
    children: [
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
