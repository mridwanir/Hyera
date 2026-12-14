import 'package:flutter/material.dart';

import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/hyera_icons.dart';
import 'aurora_page.dart';
import 'soon_card.dart';

class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context) => const AuroraPage(
    title: AuroraCopy.planner,
    children: [
      SoonCard(
        icon: HyeraIcons.clock,
        title: AuroraCopy.scheduleTitle,
        body: AuroraCopy.soonSchedule,
        openChat: true,
      ),
      pageGap,
      SoonCard(
        icon: HyeraIcons.check,
        title: AuroraCopy.tasksTitle,
        body: AuroraCopy.soonTasks,
        openChat: true,
      ),
      pageGap,
      SoonCard(
        icon: HyeraIcons.spark,
        title: AuroraCopy.projectsTitle,
        body: AuroraCopy.soonProjects,
      ),
      SampleHint(),
    ],
  );
}
