import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// Token dekoratif Pure Sanctuary yang tidak punya peran di [ColorScheme]:
/// gradient latar, halo, awan, kaca (surface semi-transparan), dan bayangan.
/// Semua nilai berasal dari [SanctuaryPalette]; tidak ada warna keras di fitur.
@immutable
class SanctuaryTheme extends ThemeExtension<SanctuaryTheme> {
  const SanctuaryTheme({
    required this.backgroundGradient,
    required this.halo,
    required this.cloud,
    required this.sky,
    required this.pink,
    required this.glassSurface,
    required this.glassBorder,
    required this.cardShadow,
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.success,
    required this.chartSecondary,
  });

  /// Gradient latar layar (atas → bawah).
  final LinearGradient backgroundGradient;

  /// Warna inti halo di belakang persona (radial, memudar ke transparan).
  final Color halo;

  final Color cloud;
  final Color sky;
  final Color pink;

  /// Surface "kaca": semi-transparan tanpa blur layar penuh.
  final Color glassSurface;
  final Color glassBorder;

  final List<BoxShadow> cardShadow;

  /// Peran peringatan (tidak ada di [ColorScheme]): ikon "Hasil belum
  /// pasti" dan kartu/catatan kuning (app-design-v1.1).
  final Color warning;
  final Color warningContainer;
  final Color onWarningContainer;

  /// Peran sukses/untung (kontras >= 4,5:1 pada surface kartu, terang dan
  /// gelap). Dipakai bersama tanda +/− agar makna tak hanya lewat warna.
  final Color success;

  /// Warna kedua grafik Finance (pasangan `primary`; bukan untung/rugi).
  final Color chartSecondary;

  factory SanctuaryTheme.fromPalette(SanctuaryPalette p) {
    final isDark = p.brightness == Brightness.dark;
    final surfaceOpacity = isDark
        ? SanctuaryEffects.surfaceOpacityDark
        : SanctuaryEffects.surfaceOpacityLight;
    final shadowOpacity = isDark
        ? SanctuaryEffects.shadowOpacityDark
        : SanctuaryEffects.shadowOpacityLight;
    return SanctuaryTheme(
      backgroundGradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [p.sky, p.background],
        stops: const [0.0, 0.55],
      ),
      halo: p.pink.withValues(alpha: isDark ? 0.35 : 0.8),
      cloud: p.cloud,
      sky: p.sky,
      pink: p.pink,
      glassSurface: p.surface.withValues(alpha: surfaceOpacity),
      glassBorder: p.border.withValues(
        alpha: SanctuaryEffects.decorativeBorderOpacity,
      ),
      cardShadow: [
        BoxShadow(
          color: p.shadow.withValues(alpha: shadowOpacity),
          blurRadius: SanctuaryEffects.shadowBlur,
          offset: const Offset(0, SanctuaryEffects.shadowOffsetY),
        ),
      ],
      warning: p.warning,
      warningContainer: p.warningContainer,
      onWarningContainer: p.onWarningContainer,
      success: p.success,
      chartSecondary: p.chartSecondary,
    );
  }

  static final SanctuaryTheme light = SanctuaryTheme.fromPalette(
    SanctuaryPalette.light,
  );
  static final SanctuaryTheme dark = SanctuaryTheme.fromPalette(
    SanctuaryPalette.dark,
  );

  /// Ambil ekstensi dari tema aktif; jatuh ke varian sesuai brightness bila
  /// ekstensi belum dipasang (mis. widget diuji dengan ThemeData polos).
  static SanctuaryTheme of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<SanctuaryTheme>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  SanctuaryTheme copyWith({
    LinearGradient? backgroundGradient,
    Color? halo,
    Color? cloud,
    Color? sky,
    Color? pink,
    Color? glassSurface,
    Color? glassBorder,
    List<BoxShadow>? cardShadow,
    Color? warning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? success,
    Color? chartSecondary,
  }) {
    return SanctuaryTheme(
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      halo: halo ?? this.halo,
      cloud: cloud ?? this.cloud,
      sky: sky ?? this.sky,
      pink: pink ?? this.pink,
      glassSurface: glassSurface ?? this.glassSurface,
      glassBorder: glassBorder ?? this.glassBorder,
      cardShadow: cardShadow ?? this.cardShadow,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      success: success ?? this.success,
      chartSecondary: chartSecondary ?? this.chartSecondary,
    );
  }

  @override
  SanctuaryTheme lerp(ThemeExtension<SanctuaryTheme>? other, double t) {
    if (other is! SanctuaryTheme) return this;
    return SanctuaryTheme(
      backgroundGradient: LinearGradient.lerp(
        backgroundGradient,
        other.backgroundGradient,
        t,
      )!,
      halo: Color.lerp(halo, other.halo, t)!,
      cloud: Color.lerp(cloud, other.cloud, t)!,
      sky: Color.lerp(sky, other.sky, t)!,
      pink: Color.lerp(pink, other.pink, t)!,
      glassSurface: Color.lerp(glassSurface, other.glassSurface, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
      success: Color.lerp(success, other.success, t)!,
      chartSecondary: Color.lerp(chartSecondary, other.chartSecondary, t)!,
    );
  }
}
