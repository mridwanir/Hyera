import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../demo/sample_mode.dart';
import '../../demo/sample_screens.dart';
import 'aurora_page.dart';
import 'soon_card.dart';

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AuroraPage(
    title: AuroraCopy.activity,
    children: ref.watch(sampleModeProvider)
        ? const [SampleActivity()]
        : const [
            SoonCard(
              icon: HyeraIcons.activity,
              title: AuroraCopy.activityTitle,
              body: AuroraCopy.soonActivity,
            ),
            SampleHint(),
          ],
  );
}
