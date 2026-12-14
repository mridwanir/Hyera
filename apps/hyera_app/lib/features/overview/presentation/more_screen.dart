import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../../core/widgets/nav_keys.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget row(HyeraIconData icon, String title, String route, {Key? key}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: SanctuarySpacing.xs),
          child: Card(
            child: ListTile(
              key: key,
              leading: HyeraIcon(icon),
              title: Text(title),
              minTileHeight: SanctuarySizes.composerMinHeight,
              onTap: () => context.push(route),
            ),
          ),
        );
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.all(SanctuarySpacing.screen),
            children: [
              row(HyeraIcons.doc, AuroraCopy.finance, AppRoutes.finance),
              row(HyeraIcons.doc, AuroraCopy.knowledge, AppRoutes.knowledge),
              row(HyeraIcons.spark, AuroraCopy.goals, AppRoutes.goals),
              row(HyeraIcons.activity, AuroraCopy.history, AppRoutes.history),
              row(
                HyeraIcons.settings,
                AuroraCopy.settings,
                AppRoutes.settings,
                key: NavKeys.settings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
