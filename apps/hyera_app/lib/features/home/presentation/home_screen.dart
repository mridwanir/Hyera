import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_shell.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
            const Card(
              child: ListTile(
                leading: Icon(Icons.science_outlined),
                title: Text('Mode demo'),
                subtitle: Text(
                  'Belum terhubung ke backend HYERA. Semua data di aplikasi '
                  'ini sintetis.',
                ),
                minTileHeight: AppSizes.minTouchTarget,
              ),
            ),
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
