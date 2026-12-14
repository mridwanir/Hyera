import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../demo/sample_mode.dart';
import '../../demo/sample_screens.dart';
import 'aurora_page.dart';
import 'soon_card.dart';

class PlannerScreen extends ConsumerWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AuroraPage(
    title: AuroraCopy.planner,
    children: ref.watch(sampleModeProvider)
        ? const [SamplePlanner()]
        : const [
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
