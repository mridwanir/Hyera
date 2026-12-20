import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../../core/widgets/nav_keys.dart';
import '../../demo/sample_mode.dart';
import '../../demo/sample_widgets.dart';
import 'aurora_page.dart';
import 'module_screen.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  static const _routes = {
    AppModule.finance: AppRoutes.finance,
    AppModule.knowledge: AppRoutes.knowledge,
    AppModule.goals: AppRoutes.goals,
    AppModule.history: AppRoutes.history,
  };

  static const _samples = {
    AppModule.finance: 'Selisih contoh Rp 3.333.000',
    AppModule.knowledge: '3 dokumen contoh',
    AppModule.goals: 'Proyek Contoh A',
    AppModule.history: '2 tindakan contoh',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sample = ref.watch(sampleModeProvider);
    final financeLive = ref.watch(
      meProvider.select((m) => m.value?.capabilities.financeRead ?? false),
    );
    return AuroraPage(
      title: AuroraCopy.more,
      children: [
        for (final MapEntry(key: module, value: route) in _routes.entries)
          _MoreRow(
            icon: module.icon,
            title: module.label,
            // Modul live punya subjudul tetap (F-APP-31); lainnya "Segera hadir".
            subtitle: sample
                ? _samples[module]!
                : (module == AppModule.finance && financeLive
                      ? AuroraCopy.financeLiveSubtitle
                      : AuroraCopy.soon),
            sample: sample,
            // Navigasi nyata, juga di Mode contoh.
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
}

/// Baris daftar: solid, satu node TalkBack per baris.
class _MoreRow extends StatelessWidget {
  const _MoreRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.sample = false,
  });

  final bool sample;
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
        subtitle: sample
            ? Wrap(
                spacing: SanctuarySpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [const SampleTag(), Text(subtitle)],
              )
            : Text(subtitle),
        minTileHeight: SanctuarySizes.composerMinHeight,
        onTap: onTap,
      ),
    ),
  );
}
