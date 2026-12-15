import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/mock_hyera_repository.dart';
import '../../../core/backend/models.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/config/aurora_flag.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/aurora_effects.dart';
import '../../../core/theme/sanctuary_theme.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/aurora_shell.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../demo/sample_copy.dart';
import '../../demo/sample_mode.dart';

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
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        // Aurora: Pengaturan adalah layar detail di dalam More.
        leading: ref.watch(auroraShellProvider)
            ? const DetailBackButton()
            : null,
        title: const Text('Pengaturan'),
      ),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            SanctuarySpacing.screen,
            SanctuarySpacing.xs,
            SanctuarySpacing.screen,
            SanctuarySpacing.lg,
          ),
          children: [
            _Group(
              title: 'Tampilan',
              help: themeSavedHint,
              children: [
                Padding(
                  padding: const EdgeInsets.all(SanctuarySpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tema',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: SanctuarySpacing.xs),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('Sistem'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('Terang'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('Gelap'),
                            ),
                          ],
                          // Prototype: segmen teks saja; terpilih = isi warna.
                          showSelectedIcon: false,
                          selected: {mode},
                          onSelectionChanged: (s) =>
                              ref.read(themeModeProvider.notifier).set(s.first),
                        ),
                      ),
                      if (ref.watch(themeSaveFailedProvider)) ...[
                        const SizedBox(height: SanctuarySpacing.sm),
                        const ThemePersistenceNote(),
                      ],
                    ],
                  ),
                ),
                if (ref.watch(auroraShellProvider)) ...[
                  SwitchListTile(
                    title: const Text(AuroraCopy.reduceEffects),
                    subtitle: const Text(AuroraCopy.reduceEffectsHelp),
                    value: ref.watch(reduceEffectsProvider),
                    onChanged: (v) =>
                        ref.read(reduceEffectsProvider.notifier).set(v),
                  ),
                  SwitchListTile(
                    title: const Text(SampleCopy.toggle),
                    subtitle: const Text(SampleCopy.toggleHelp),
                    value: ref.watch(sampleModeProvider),
                    onChanged: (v) =>
                        ref.read(sampleModeProvider.notifier).set(v),
                  ),
                ],
              ],
            ),
            _Group(
              title: 'Perangkat',
              children: [
                ListTile(
                  leading: const HyeraIcon(HyeraIcons.phone),
                  title: Text(me?.device.deviceName ?? 'Memuat…'),
                  subtitle: Text(
                    me == null
                        ? ''
                        : 'ID ${me.device.deviceId.split('-').first} · berlaku '
                              'sampai ${formatDate(me.device.expiresAt)}',
                  ),
                ),
              ],
            ),
            if (base is MockHyeraRepository)
              _Group(
                title: 'Simulasi mock (mode demo)',
                children: [
                  Padding(
                    padding: const EdgeInsets.all(SanctuarySpacing.md),
                    child: DropdownButtonFormField<MockScenario>(
                      initialValue: ref.watch(mockScenarioProvider),
                      isExpanded: true,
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
                  ),
                  ListTile(
                    enabled: me != null,
                    leading: const HyeraIcon(HyeraIcons.stopped),
                    title: const Text('Cabut perangkat ini'),
                    subtitle: const Text('Meniru CLI revoke'),
                    minTileHeight: AppSizes.minTouchTarget,
                    onTap: me == null
                        ? null
                        : () {
                            base.revokeDevice(me.device.deviceId);
                            ref.invalidate(meProvider);
                          },
                  ),
                ],
              ),
            _Group(
              title: 'Tentang dan sistem',
              children: [
                const ListTile(
                  leading: HyeraIcon(HyeraIcons.alert),
                  title: Text('Versi aplikasi'),
                  subtitle: Text('${AppConfig.appVersion} (debug)'),
                ),
                ListTile(
                  leading: const HyeraIcon(HyeraIcons.storage),
                  title: const Text('Sumber data'),
                  subtitle: Text(
                    config.repositoryMode == RepositoryMode.mock
                        ? 'Mock sintetis (tanpa jaringan)'
                        : 'Gateway HYERA (HTTPS)',
                  ),
                ),
                ListTile(
                  leading: const HyeraIcon(HyeraIcons.doc),
                  title: const Text('Kontrak API'),
                  subtitle: Text(contract ?? 'belum terdeteksi'),
                ),
              ],
            ),
            const SizedBox(height: SanctuarySpacing.xs),
            OutlinedButton.icon(
              onPressed: () => _logout(context, ref, me),
              icon: const HyeraIcon(HyeraIcons.logout),
              label: const Text('Logout'),
              style: OutlinedButton.styleFrom(
                foregroundColor: scheme.error,
                side: BorderSide(color: scheme.error),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grup pengaturan: judul seksi + kartu berisi baris.
/// Copy D5 (`appV02`).
const themeSavedHint = 'Pilihan tema disimpan di HP ini.';
const themeSaveFailedText =
    'Tema dipakai sekarang, tapi belum bisa disimpan. Saat aplikasi dibuka '
    'lagi, tema kembali ke Sistem.';

/// `ThemePersistenceNote` (D5): tampil hanya saat menyimpan tema gagal.
class ThemePersistenceNote extends StatelessWidget {
  const ThemePersistenceNote({super.key});

  @override
  Widget build(BuildContext context) {
    final sanctuary = SanctuaryTheme.of(context);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: sanctuary.warningContainer,
          borderRadius: BorderRadius.circular(SanctuaryRadius.small),
        ),
        child: Padding(
          padding: const EdgeInsets.all(SanctuarySpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HyeraIcon(
                HyeraIcons.alert,
                size: 16,
                color: sanctuary.onWarningContainer,
              ),
              const SizedBox(width: SanctuarySpacing.xs),
              Expanded(
                child: Text(
                  themeSaveFailedText,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: sanctuary.onWarningContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children, this.help});

  final String title;
  final List<Widget> children;

  /// Teks bantuan di bawah judul grup (warna `text`, aman di atas gradient).
  final String? help;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SanctuarySpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SanctuarySpacing.xs,
              SanctuarySpacing.xs,
              SanctuarySpacing.xs,
              SanctuarySpacing.xs,
            ),
            child: Semantics(
              header: true,
              child: Text(
                title,
                // Teks di atas gradient memakai warna teks utama (kontras
                // `textMuted` di atas `sky` hanya 4,24 < 4,5).
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ),
          if (help != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SanctuarySpacing.xs,
                0,
                SanctuarySpacing.xs,
                SanctuarySpacing.xs,
              ),
              child: Text(
                help!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          Card(child: Column(children: children)),
        ],
      ),
    );
  }
}
