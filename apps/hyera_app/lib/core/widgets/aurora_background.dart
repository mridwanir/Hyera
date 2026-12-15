import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import '../theme/aurora_effects.dart';

/// Intensitas latar: `home` penuh, `chat` hanya pita tipis di atas.
enum AuroraIntensity { home, chat }

/// Latar atmosfer **statis** (tanpa animasi), di luar semantics. Teks yang
/// langsung di atasnya hanya boleh berwarna `text`.
class AuroraBackground extends ConsumerWidget {
  const AuroraBackground({
    super.key,
    required this.child,
    this.intensity = AuroraIntensity.home,
  });

  final Widget child;
  final AuroraIntensity intensity;

  /// Tinggi pita atmosfer di Chat.
  static const chatBand = 140.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? SanctuaryPalette.dark
        : SanctuaryPalette.light;
    final effects = auroraEffectsOf(context, ref);
    return ColoredBox(
      color: palette.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (effects)
            ExcludeSemantics(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: intensity == AuroraIntensity.home
                      ? _HomeMesh(palette)
                      : _ChatBand(palette),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class _HomeMesh extends StatelessWidget {
  const _HomeMesh(this.palette);

  final SanctuaryPalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: p.brightness == Brightness.dark
              ? [p.background, p.auroraMist, p.auroraBloom]
              : [p.background, p.surfaceElevated, p.auroraBloom, p.auroraMist],
        ),
      ),
      // Cahaya di belakang persona, bukan di belakang teks.
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.25),
            radius: 0.55,
            colors: [
              p.accent.withValues(alpha: 0.4),
              p.accent.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatBand extends StatelessWidget {
  const _ChatBand(this.palette);

  final SanctuaryPalette palette;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: SizedBox(
      width: double.infinity,
      height: AuroraBackground.chatBand,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [palette.auroraMist, palette.background],
          ),
        ),
      ),
    ),
  );
}
