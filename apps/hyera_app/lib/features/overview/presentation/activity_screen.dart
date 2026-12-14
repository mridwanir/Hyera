import 'package:flutter/material.dart';

import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/hyera_icons.dart';
import 'aurora_page.dart';
import 'soon_card.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) => const AuroraPage(
    title: AuroraCopy.activity,
    children: [
      SoonCard(
        icon: HyeraIcons.activity,
        title: AuroraCopy.activityTitle,
        body: AuroraCopy.soonActivity,
      ),
      SampleHint(),
    ],
  );
}
