import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/backend/models.dart';
import '../../../core/backend/repository_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../../core/widgets/hyera_persona.dart';
import '../../../core/widgets/state_views.dart';

/// Jam lokal untuk sapaan. Dapat di-override di test agar deterministik.
final homeClockProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Sapaan menurut jam lokal (bukan inferensi suasana hati).
String greetingForHour(int hour) {
  if (hour >= 4 && hour < 11) return 'Selamat pagi';
  if (hour >= 11 && hour < 15) return 'Selamat siang';
  if (hour >= 15 && hour < 18) return 'Selamat sore';
  return 'Selamat malam';
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final mode = ref.watch(appConfigProvider).repositoryMode;
    final me = ref.watch(meProvider).value;
    final greeting = greetingForHour(ref.watch(homeClockProvider)().hour);
    final name = me?.displayName;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              SanctuarySpacing.screen,
              SanctuarySpacing.md,
              SanctuarySpacing.screen,
              SanctuarySpacing.lg,
            ),
            children: [
              const _Header(),
              const SizedBox(height: SanctuarySpacing.lg),
              Semantics(
                header: true,
                child: Text(
                  name == null || name.isEmpty ? greeting : '$greeting, $name',
                  style: textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: SanctuarySpacing.xs),
              const SizedBox(
                height: SanctuarySizes.heroRegion,
                child: Center(child: HyeraPersona.hero()),
              ),
              const SizedBox(height: SanctuarySpacing.md),
              _ChatEntry(capabilities: me?.capabilities),
              const SizedBox(height: SanctuarySpacing.sm),
              const ServiceStatusCard(),
              if (mode == RepositoryMode.mock) ...[
                const SizedBox(height: SanctuarySpacing.sm),
                const DemoModeCard(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const HyeraPersona.avatar(),
        const SizedBox(width: SanctuarySpacing.sm),
        Text('HYERA', style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }
}

/// Kartu repository mock (berbeda dari "Mode contoh" Aurora).
class DemoModeCard extends StatelessWidget {
  const DemoModeCard({super.key});

  @override
  Widget build(BuildContext context) => const Card(
    child: ListTile(
      leading: HyeraIcon(HyeraIcons.flask),
      title: Text('Mode demo'),
      subtitle: Text(
        'Belum terhubung ke backend HYERA. Semua data di aplikasi ini '
        'sintetis.',
      ),
      minTileHeight: AppSizes.minTouchTarget,
    ),
  );
}

/// `text_chat: false`: status dan panduan Telegram, bukan kotak tulis aktif.
class ChatUnavailableCard extends StatelessWidget {
  const ChatUnavailableCard({super.key});

  @override
  Widget build(BuildContext context) => const Card(
    child: ListTile(
      leading: HyeraIcon(HyeraIcons.chat),
      title: Text('Chat belum tersedia'),
      subtitle: Text(
        'Server HYERA belum membuka chat untuk aplikasi. Gunakan Telegram '
        'untuk sementara.',
      ),
      minTileHeight: AppSizes.minTouchTarget,
    ),
  );
}

/// Pintu masuk ke Chat. Hanya muncul bila server membuka `text_chat`;
/// tidak membawa draft dan tidak mengirim apa pun. Bila belum tersedia,
/// tampil status dan panduan Telegram (bukan composer aktif).
class _ChatEntry extends StatelessWidget {
  const _ChatEntry({required this.capabilities});

  final Capabilities? capabilities;

  @override
  Widget build(BuildContext context) {
    final caps = capabilities;
    if (caps == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    if (!caps.textChat) return const ChatUnavailableCard();
    return Semantics(
      button: true,
      label: 'Tanya HYERA',
      excludeSemantics: true,
      child: Material(
        color: scheme.surface,
        shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go(AppRoutes.chat),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SanctuarySizes.composerMinHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SanctuarySpacing.lg,
                vertical: SanctuarySpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tanya HYERA…',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  HyeraIcon(HyeraIcons.send, color: scheme.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Status koneksi ringkas dari data nyata (health + me). Info teknis
/// (kontrak API, perangkat) ada di Pengaturan.
class ServiceStatusCard extends ConsumerWidget {
  const ServiceStatusCard({super.key});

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
    final view = AsyncValueView<(HealthStatus, Me)>(
      value: combined,
      empty: const SizedBox.shrink(),
      errorMessage: 'Status layanan belum bisa dimuat.',
      onRetry: () {
        ref
          ..invalidate(healthProvider)
          ..invalidate(meProvider);
      },
      data: (d) => ListTile(
        leading: HyeraIcon(
          HyeraIcons.cloudDone,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: const Text('Terhubung ke HYERA'),
        subtitle: Text('Layanan: ${d.$1.status}'),
        minTileHeight: AppSizes.minTouchTarget,
      ),
    );
    // F-APP-26: `AnimatedSize` berdurasi 0 melempar assertion; dengan reduced
    // motion kartu berubah ukuran langsung tanpa widget itu.
    final duration = SanctuaryMotion.resolve(context, SanctuaryMotion.micro);
    return Card(
      child: duration == Duration.zero
          ? view
          : AnimatedSize(duration: duration, child: view),
    );
  }
}
