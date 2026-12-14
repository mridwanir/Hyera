import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/frosted_surface.dart';
import '../../../core/widgets/hyera_icons.dart';

/// `SoonCard`: area tanpa sumber data. Jujur: tanpa angka, skeleton, atau
/// progres, dan tidak memanggil endpoint apa pun.
class SoonCard extends StatelessWidget {
  const SoonCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.openChat = false,
  });

  final HyeraIconData icon;
  final String title;
  final String body;

  /// Hanya bila Core sudah bisa menjawab topiknya. Membuka Chat tanpa mengisi
  /// atau mengirim apa pun.
  final bool openChat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return FrostedSurface(
      child: Padding(
        padding: const EdgeInsets.all(SanctuarySpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HyeraIcon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: SanctuarySpacing.xs),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title, style: theme.textTheme.titleMedium),
                  ),
                ),
              ],
            ),
            const SizedBox(height: SanctuarySpacing.xs),
            const _SoonLabel(),
            const SizedBox(height: SanctuarySpacing.xs),
            Text(body, style: theme.textTheme.bodyMedium),
            if (openChat) ...[
              const SizedBox(height: SanctuarySpacing.xs),
              OutlinedButton(
                onPressed: () => context.go(AppRoutes.chat),
                child: const Text(AuroraCopy.soonOpenChat),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SoonLabel extends StatelessWidget {
  const _SoonLabel();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SanctuarySpacing.xs,
          vertical: 2,
        ),
        child: Text(AuroraCopy.soon, style: theme.textTheme.labelMedium),
      ),
    );
  }
}

/// "Ingin melihat susunannya? …" di bawah daftar kartu; membuka Pengaturan.
class SampleHint extends StatelessWidget {
  const SampleHint({super.key});

  @override
  Widget build(BuildContext context) => TextButton(
    // Di atas gradient hanya warna `text`.
    style: TextButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.onSurface,
    ),
    onPressed: () => context.push(AppRoutes.settings),
    child: const Text(
      AuroraCopy.soonSampleHint,
      textAlign: TextAlign.center,
      style: TextStyle(decoration: TextDecoration.underline),
    ),
  );
}
