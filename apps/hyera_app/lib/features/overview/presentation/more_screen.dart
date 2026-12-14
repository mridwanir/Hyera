import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../../core/widgets/nav_keys.dart';
import 'aurora_page.dart';
import 'module_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  static const _routes = {
    AppModule.finance: AppRoutes.finance,
    AppModule.knowledge: AppRoutes.knowledge,
    AppModule.goals: AppRoutes.goals,
    AppModule.history: AppRoutes.history,
  };

  @override
  Widget build(BuildContext context) => AuroraPage(
    title: AuroraCopy.more,
    children: [
      for (final MapEntry(key: module, value: route) in _routes.entries)
        _MoreRow(
          icon: module.icon,
          title: module.label,
          subtitle: AuroraCopy.soon,
          onTap: () => context.push(route),
        ),
      _MoreRow(
        key: NavKeys.settings,
        icon: HyeraIcons.settings,
        title: AuroraCopy.settings,
        subtitle: AuroraCopy.settingsSubtitle,
        onTap: () => context.push(AppRoutes.settings),
      ),
    ],
  );
}

/// Baris daftar: solid, satu node TalkBack per baris.
class _MoreRow extends StatelessWidget {
  const _MoreRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final HyeraIconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: SanctuarySpacing.xs),
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: HyeraIcon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        minTileHeight: SanctuarySizes.composerMinHeight,
        onTap: onTap,
      ),
    ),
  );
}
