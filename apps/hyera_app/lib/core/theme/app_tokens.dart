import 'package:flutter/material.dart';

/// Token desain dasar HYERA: warna, spacing, radius, ukuran sentuh.
abstract final class AppColors {
  /// Warna benih Material 3. Palet light/dark diturunkan darinya.
  static const Color seed = Color(0xFF3F51B5);
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 20;
}

abstract final class AppSizes {
  /// Target sentuh minimum (Material / WCAG): 48 dp.
  static const double minTouchTarget = 48;

  /// Lebar layar mulai memakai NavigationRail (tablet / landscape).
  static const double wideLayoutBreakpoint = 840;

  /// Lebar maksimum konten agar teks tetap nyaman dibaca di layar lebar.
  static const double maxContentWidth = 720;
}

// ---------------------------------------------------------------------------
// Pure Sanctuary v1.0 (docs/app/design/design-tokens.json).
// Token baru berada di kelas terpisah; nilai AppSpacing/AppRadius/AppSizes di
// atas tidak berubah (brief §4.1).
// ---------------------------------------------------------------------------

/// Palet peran warna Sanctuary untuk satu tema.
@immutable
class SanctuaryPalette {
  const SanctuaryPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfaceElevated,
    required this.text,
    required this.textMuted,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.pink,
    required this.border,
    required this.outlineStrong,
    required this.focus,
    required this.success,
    required this.warning,
    required this.error,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.info,
    required this.chartSecondary,
    required this.disabledText,
    required this.disabledSurface,
    required this.cloud,
    required this.sky,
    required this.shadow,
    required this.auroraMist,
    required this.auroraBloom,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color surfaceElevated;
  final Color text;
  final Color textMuted;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color pink;
  final Color border;
  final Color outlineStrong;
  final Color focus;
  final Color success;
  final Color warning;
  final Color error;

  /// Container status (app-design-v1.1, menutup VD-B13): kartu "Gagal
  /// diproses" (error) dan "Hasil belum pasti"/catatan tema (warning).
  final Color errorContainer;
  final Color onErrorContainer;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color info;

  /// Warna kedua grafik Finance (app-v0.4.2, FV-01): pasangan `primary` untuk
  /// batang/segmen kedua. Bukan untung/rugi (itu `success`/`error`).
  final Color chartSecondary;
  final Color disabledText;
  final Color disabledSurface;
  final Color cloud;
  final Color sky;
  final Color shadow;

  /// Atmosfer Aurora (dekoratif, `app-design-v2.0`).
  final Color auroraMist;
  final Color auroraBloom;

  static const SanctuaryPalette light = SanctuaryPalette(
    brightness: Brightness.light,
    background: Color(0xFFFFF8F6),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF7F0FC),
    surfaceElevated: Color(0xFFE5D9FF),
    text: Color(0xFF5A4065),
    textMuted: Color(0xFF75647E),
    primary: Color(0xFF7055BC),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFB8B9FF),
    pink: Color(0xFFFFD6E8),
    border: Color(0xFFC6B4D3),
    outlineStrong: Color(0xFF8D789C),
    focus: Color(0xFF7055BC),
    success: Color(0xFF357A58),
    warning: Color(0xFF895714),
    error: Color(0xFFB73D4F),
    errorContainer: Color(0xFFFBE3E6),
    onErrorContainer: Color(0xFF5A4065),
    warningContainer: Color(0xFFFBEBD3),
    onWarningContainer: Color(0xFF5A4065),
    info: Color(0xFF405C97),
    chartSecondary: Color(0xFFA05C87),
    disabledText: Color(0xFF75647E),
    disabledSurface: Color(0xFFEDE5F0),
    cloud: Color(0xFFFFF9FF),
    sky: Color(0xFFE5D9FF),
    shadow: Color(0xFF77609C),
    auroraMist: Color(0xFFD6E9FF),
    auroraBloom: Color(0xFFFFD6E8),
  );

  static const SanctuaryPalette dark = SanctuaryPalette(
    brightness: Brightness.dark,
    background: Color(0xFF1C1726),
    surface: Color(0xFF2B2238),
    surfaceSubtle: Color(0xFF30263D),
    surfaceElevated: Color(0xFF3D304E),
    text: Color(0xFFF7F2FC),
    textMuted: Color(0xFFC4B4D3),
    primary: Color(0xFFB8A5F5),
    onPrimary: Color(0xFF241932),
    accent: Color(0xFFB8A5F5),
    pink: Color(0xFFE5B4CF),
    border: Color(0xFF57476B),
    outlineStrong: Color(0xFF9D8BB3),
    focus: Color(0xFFB8A5F5),
    success: Color(0xFF83D5AA),
    warning: Color(0xFFFFD18B),
    error: Color(0xFFFFB1BC),
    errorContainer: Color(0xFF4A2A38),
    onErrorContainer: Color(0xFFFFB1BC),
    warningContainer: Color(0xFF43361F),
    onWarningContainer: Color(0xFFFFD18B),
    info: Color(0xFFAFC5FF),
    chartSecondary: Color(0xFFB96AAE),
    disabledText: Color(0xFFB2A1C0),
    disabledSurface: Color(0xFF3D304E),
    cloud: Color(0xFF67548B),
    sky: Color(0xFF463464),
    shadow: Color(0xFF000000),
    auroraMist: Color(0xFF353052),
    auroraBloom: Color(0xFF58344F),
  );

  static SanctuaryPalette of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}

abstract final class SanctuarySpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double screen = 20;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 40;
  static const double heroGap = 48;
}

abstract final class SanctuaryRadius {
  static const double small = 12;
  static const double medium = 16;
  static const double card = 24;
  static const double large = 28;
  static const double composer = 30;
  static const double navigation = 32;
  static const double pill = 999;
}

abstract final class SanctuarySizes {
  static const double touchTargetMin = 48;
  static const double icon = 24;
  static const double avatar = 40;
  static const double chatAvatar = 32;
  static const double heroMin = 160;
  static const double heroPreferred = 205;
  static const double heroMax = 220;
  static const double heroRegion = 244;
  static const double composerMinHeight = 56;
  static const double navItemMinHeight = 56;
  static const double navCentral = 64;
  static const double drawerMaxWidth = 320;
  static const double navInset = 20;
  static const double wideBreakpoint = 840;
  static const double maxContentWidth = 720;
}

abstract final class SanctuaryMotion {
  static const Duration micro = Duration(milliseconds: 180);
  static const Duration transition = Duration(milliseconds: 280);
  static const Duration reduced = Duration.zero;

  /// Durasi efektif: nol bila sistem meminta animasi dimatikan (reduced
  /// motion / "Hapus animasi" di Android).
  static Duration resolve(BuildContext context, Duration normal) =>
      MediaQuery.disableAnimationsOf(context) ? reduced : normal;
}

abstract final class SanctuaryEffects {
  /// Sigma blur frosted (`blurSigmaMax`).
  static const double blurSigma = 12;
  static const double surfaceOpacityLight = 0.92;
  static const double surfaceOpacityDark = 0.91;
  static const double shadowBlur = 18;
  static const double shadowOffsetY = 6;
  static const double shadowOpacityLight = 0.12;
  static const double shadowOpacityDark = 0.25;
  static const double decorativeBorderOpacity = 0.5;
}
