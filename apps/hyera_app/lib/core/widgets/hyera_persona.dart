import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/sanctuary_theme.dart';
import 'hyera_icons.dart';

/// Persona HYERA (kelinci krem) dari aset asli `neutral.png`.
///
/// Aset dipakai apa adanya: `BoxFit.contain`, tanpa recolor, mirror, stretch,
/// atau crop. Halo adalah layer terpisah di belakang gambar. Persona murni
/// dekoratif secara default (dikeluarkan dari semantics); beri
/// [semanticLabel] hanya bila persona menyampaikan state.
class HyeraPersona extends StatelessWidget {
  const HyeraPersona({
    super.key,
    required this.size,
    this.showHalo = false,
    this.semanticLabel,
  });

  /// Hero 160–220 dp (disarankan 205).
  const HyeraPersona.hero({
    super.key,
    this.size = SanctuarySizes.heroPreferred,
    this.showHalo = true,
    this.semanticLabel,
  });

  /// Avatar header 40 dp.
  const HyeraPersona.avatar({
    super.key,
    this.size = SanctuarySizes.avatar,
    this.showHalo = false,
    this.semanticLabel,
  });

  /// Avatar pesan chat 32 dp.
  const HyeraPersona.chatAvatar({
    super.key,
    this.size = SanctuarySizes.chatAvatar,
    this.showHalo = false,
    this.semanticLabel,
  });

  static const String neutralAsset = 'assets/persona/png/neutral.png';

  final double size;
  final bool showHalo;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final sanctuary = SanctuaryTheme.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final image = Image.asset(
      neutralAsset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      cacheWidth: (size * dpr).round(),
      excludeFromSemantics: true,
      errorBuilder: (context, _, _) => _PersonaFallback(size: size),
    );
    Widget content = SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (showHalo)
            ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      sanctuary.halo,
                      sanctuary.halo.withValues(alpha: 0),
                    ],
                  ),
                ),
                child: SizedBox.square(dimension: size * 1.1),
              ),
            ),
          image,
        ],
      ),
    );
    // Halo boleh sedikit melebihi kotak persona tanpa memengaruhi layout.
    if (showHalo) {
      content = OverflowBox(
        maxWidth: size * 1.1,
        maxHeight: size * 1.1,
        child: content,
      );
      content = SizedBox(width: size, height: size, child: content);
    }
    if (semanticLabel == null) return ExcludeSemantics(child: content);
    return Semantics(image: true, label: semanticLabel, child: content);
  }
}

/// Fallback statis bila aset gagal dimuat: bukan tiruan karakter, hanya
/// penanda netral.
class _PersonaFallback extends StatelessWidget {
  const _PersonaFallback({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: scheme.primaryContainer,
      ),
      child: SizedBox.square(
        dimension: size,
        child: HyeraIcon(
          HyeraIcons.spark,
          size: size * 0.45,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}
