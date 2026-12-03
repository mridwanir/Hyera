import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/mock_hyera_repository.dart';
import '../../../core/backend/models.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/app_shell.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref, Me? me) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout dari HP ini?'),
        content: const Text(
          'Perangkat ini akan dicabut di server. Untuk masuk lagi perlu '
          'kode pairing baru.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref
        .read(sessionProvider.notifier)
        .logout(deviceId: me?.device.deviceId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final config = ref.watch(appConfigProvider);
    final me = ref.watch(meProvider).value;
    final base = ref.watch(baseRepositoryProvider);
    final contract = ref
        .watch(healthProvider)
        .whenOrNull(data: (h) => h.apiContractVersion);
    final titleStyle = Theme.of(context).textTheme.titleSmall;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text('Perangkat', style: titleStyle),
            ListTile(
              leading: const Icon(Icons.smartphone),
              title: Text(me?.device.deviceName ?? 'Memuat…'),
              subtitle: Text(
                me == null
                    ? ''
                    : 'ID ${me.device.deviceId.split('-').first} · berlaku '
                          'sampai ${formatDate(me.device.expiresAt)}',
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _logout(context, ref, me),
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Tema', style: titleStyle),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text('Sistem'),
                  icon: Icon(Icons.brightness_auto),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('Terang'),
                  icon: Icon(Icons.light_mode),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text('Gelap'),
                  icon: Icon(Icons.dark_mode),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (s) =>
                  ref.read(themeModeProvider.notifier).set(s.first),
            ),
            if (base is MockHyeraRepository) ...[
              const SizedBox(height: AppSpacing.lg),
              Text('Simulasi mock', style: titleStyle),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<MockScenario>(
                initialValue: ref.watch(mockScenarioProvider),
                decoration: const InputDecoration(labelText: 'Skenario'),
                items: [
                  for (final s in MockScenario.values)
                    DropdownMenuItem(value: s, child: Text(s.label)),
                ],
                onChanged: (s) {
                  if (s == null) return;
                  ref.read(mockScenarioProvider.notifier).set(s);
                  ref
                    ..invalidate(healthProvider)
                    ..invalidate(meProvider);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: me == null
                      ? null
                      : () {
                          base.revokeDevice(me.device.deviceId);
                          ref.invalidate(meProvider);
                        },
                  icon: const Icon(Icons.block),
                  label: const Text('Cabut perangkat ini (meniru CLI revoke)'),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Text('Tentang', style: titleStyle),
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Versi aplikasi'),
              subtitle: Text('${AppConfig.appVersion} (debug)'),
            ),
            ListTile(
              leading: const Icon(Icons.storage_outlined),
              title: const Text('Sumber data'),
              subtitle: Text(
                config.repositoryMode == RepositoryMode.mock
                    ? 'Mock sintetis (tanpa jaringan)'
                    : 'Gateway HYERA (HTTPS)',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Kontrak API'),
              subtitle: Text(contract ?? 'belum terdeteksi'),
            ),
          ],
        ),
      ),
    );
  }
}
