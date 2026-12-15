import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import '../theme/aurora_effects.dart';
import '../theme/sanctuary_theme.dart';

/// Permukaan frosted `app-design-v2.0`. Blur memakai **satu grup backdrop per
/// layar** (`BackdropGroup` di shell/bingkai detail): hanya untuk kapsul nav
/// dan paling banyak 4 kartu ringkasan, tidak pernah per baris daftar.
/// "Kurangi efek" → solid penuh.
class FrostedSurface extends ConsumerWidget {
  const FrostedSurface({
    super.key,
    required this.child,
    this.radius = SanctuaryRadius.card,
  });

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effects = auroraEffectsOf(context, ref);
    final sanctuary = SanctuaryTheme.of(context);
    final scheme = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(radius);
    Widget surface = Material(
      color: effects ? sanctuary.glassSurface : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: BorderSide(
          color: effects ? sanctuary.glassBorder : scheme.outlineVariant,
        ),
      ),
      child: child,
    );
    if (effects) {
      surface = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter.grouped(
          filter: ImageFilter.blur(
            sigmaX: SanctuaryEffects.blurSigma,
            sigmaY: SanctuaryEffects.blurSigma,
          ),
          child: surface,
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        // `outer` tanpa offset: bayangan tidak menggelapkan permukaan tembus
        // pandang dan tidak meninggalkan celah di bawahnya.
        boxShadow: [
          for (final s in sanctuary.cardShadow)
            BoxShadow(
              color: s.color,
              blurRadius: s.blurRadius,
              blurStyle: BlurStyle.outer,
            ),
        ],
      ),
      child: surface,
    );
  }
}
