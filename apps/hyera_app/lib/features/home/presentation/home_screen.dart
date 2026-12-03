import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/backend/models.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/state_views.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final mode = ref.watch(appConfigProvider).repositoryMode;
    return Scaffold(
      appBar: AppBar(title: const Text('HYERA')),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text('Selamat datang', style: textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'HYERA App masih tahap fondasi. Telegram tetap menjadi '
              'channel utama.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (mode == RepositoryMode.mock)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.science_outlined),
                  title: Text('Mode demo'),
                  subtitle: Text(
                    'Belum terhubung ke backend HYERA. Semua data di '
                    'aplikasi ini sintetis.',
                  ),
                  minTileHeight: AppSizes.minTouchTarget,
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            const _ServiceStatusCard(),
            const SizedBox(height: AppSpacing.sm),
            Card(
              child: ListTile(
                leading: const Icon(Icons.chat_bubble_outline),
                title: const Text('Buka Chat'),
                trailing: const Icon(Icons.chevron_right),
                minTileHeight: AppSizes.minTouchTarget,
                onTap: () => context.go(AppRoutes.chat),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceStatusCard extends ConsumerWidget {
  const _ServiceStatusCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(healthProvider);
    final me = ref.watch(meProvider);
    final combined = switch ((health, me)) {
      (AsyncData(value: final h), AsyncData(value: final m)) => AsyncData((
        h,
        m,
      )),
      (AsyncError(:final error, :final stackTrace), _) ||
      (
        _,
        AsyncError(:final error, :final stackTrace),
      ) => AsyncError<(HealthStatus, Me)>(error, stackTrace),
      _ => const AsyncLoading<(HealthStatus, Me)>(),
    };
    return Card(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        child: AsyncValueView<(HealthStatus, Me)>(
          value: combined,
          empty: const SizedBox.shrink(),
          errorMessage: 'Status layanan belum bisa dimuat.',
          onRetry: () {
            ref
              ..invalidate(healthProvider)
              ..invalidate(meProvider);
          },
          data: (d) => ListTile(
            leading: const Icon(Icons.cloud_done_outlined),
            title: Text('Layanan: ${d.$1.status}'),
            subtitle: Text(
              'Halo, ${d.$2.displayName} (${d.$2.device.deviceName})\n'
              'Kontrak API: ${d.$1.apiContractVersion}',
            ),
            isThreeLine: true,
          ),
        ),
      ),
    );
  }
}
