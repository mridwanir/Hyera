import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../theme/app_tokens.dart';
import 'aurora_copy.dart';
import 'hyera_icons.dart';

/// Drawer kiri di Chat (`navigation-specifications.md` §Drawer). Solid, bisa
/// digulir. Tujuan akar menutup Chat; layar detail dibuka di atasnya sehingga
/// Back kembali ke Chat.
class HyeraDrawer extends StatelessWidget {
  const HyeraDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final router = GoRouter.of(context);
    void close() => Scaffold.of(context).closeDrawer();

    Widget entry(
      HyeraIconData icon,
      String label, {
      VoidCallback? then,
      bool selected = false,
    }) => ListTile(
      leading: HyeraIcon(icon),
      title: Text(label),
      selected: selected,
      selectedColor: scheme.onSurface,
      selectedTileColor: scheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SanctuaryRadius.medium),
      ),
      minTileHeight: SanctuarySizes.composerMinHeight,
      onTap: () {
        close();
        then?.call();
      },
    );

    Widget group(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(
        SanctuarySpacing.xs,
        SanctuarySpacing.sm,
        SanctuarySpacing.xs,
        SanctuarySpacing.xxs,
      ),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );

    return Drawer(
      backgroundColor: scheme.surface,
      // Selalu sisakan minimal 56 dp scrim.
      width: math.min(
        SanctuarySizes.drawerMaxWidth,
        MediaQuery.sizeOf(context).width - 56,
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: SanctuarySpacing.sm,
            vertical: SanctuarySpacing.xs,
          ),
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: AuroraCopy.closeMenu,
                icon: const HyeraIcon(HyeraIcons.close),
                onPressed: close,
              ),
            ),
            group(AuroraCopy.drawerSanctuary),
            entry(
              HyeraIcons.home,
              AuroraCopy.home,
              then: () => router.go(AppRoutes.home),
            ),
            entry(HyeraIcons.chat, AuroraCopy.chat, selected: true),
            entry(
              HyeraIcons.activity,
              AuroraCopy.activity,
              then: () => router.go(AppRoutes.activity),
            ),
            group(AuroraCopy.drawerWorkspace),
            entry(
              HyeraIcons.planner,
              AuroraCopy.planner,
              then: () => router.go(AppRoutes.planner),
            ),
            entry(
              HyeraIcons.doc,
              AuroraCopy.finance,
              then: () => router.push(AppRoutes.finance),
            ),
            entry(
              HyeraIcons.doc,
              AuroraCopy.knowledge,
              then: () => router.push(AppRoutes.knowledge),
            ),
            entry(
              HyeraIcons.spark,
              AuroraCopy.goals,
              then: () => router.push(AppRoutes.goals),
            ),
            group(AuroraCopy.drawerSystem),
            entry(
              HyeraIcons.history,
              AuroraCopy.history,
              then: () => router.push(AppRoutes.history),
            ),
            entry(
              HyeraIcons.settings,
              AuroraCopy.settings,
              then: () => router.push(AppRoutes.settings),
            ),
          ],
        ),
      ),
    );
  }
}
