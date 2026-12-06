import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'sanctuary_theme.dart';

/// Tema light/dark HYERA (Pure Sanctuary v1.0, Material 3).
///
/// [ColorScheme] dipetakan eksplisit dari [SanctuaryPalette], bukan
/// diturunkan dari seed, supaya pasangan warna dapat diuji kontrasnya.
/// Font memakai font sistem sampai owner menyediakan TTF berlisensi (D2).
abstract final class AppTheme {
  static ThemeData light() => _build(SanctuaryPalette.light);

  static ThemeData dark() => _build(SanctuaryPalette.dark);

  /// Pemetaan peran Material → token Sanctuary. Publik agar bisa diuji.
  static ColorScheme colorSchemeFor(SanctuaryPalette p) {
    final isDark = p.brightness == Brightness.dark;
    // Container error: tidak ada di design-tokens.json; diturunkan dari
    // `error` dan dicek kontrasnya di test.
    final errorContainer = isDark
        ? const Color(0xFF4A2A38)
        : const Color(0xFFFBE3E6);
    return ColorScheme(
      brightness: p.brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.surfaceElevated,
      onPrimaryContainer: p.text,
      secondary: p.primary,
      onSecondary: p.onPrimary,
      secondaryContainer: p.surfaceElevated,
      onSecondaryContainer: p.text,
      tertiary: p.info,
      onTertiary: p.background,
      tertiaryContainer: p.pink,
      onTertiaryContainer: isDark ? p.background : p.text,
      error: p.error,
      onError: isDark ? p.background : p.surface,
      errorContainer: errorContainer,
      onErrorContainer: isDark ? p.error : p.text,
      surface: p.surface,
      onSurface: p.text,
      onSurfaceVariant: p.textMuted,
      surfaceDim: p.background,
      surfaceBright: p.surface,
      surfaceContainerLowest: p.background,
      surfaceContainerLow: p.surface,
      surfaceContainer: p.surfaceSubtle,
      surfaceContainerHigh: p.surfaceElevated,
      surfaceContainerHighest: p.surfaceElevated,
      outline: p.outlineStrong,
      outlineVariant: p.border,
      shadow: p.shadow,
      scrim: const Color(0xFF000000),
      inverseSurface: p.text,
      onInverseSurface: p.background,
      inversePrimary: p.accent,
      surfaceTint: Colors.transparent,
    );
  }

  static TextTheme _textTheme(TextTheme base, SanctuaryPalette p) {
    TextStyle role(double size, FontWeight weight, double height) =>
        TextStyle(fontSize: size, fontWeight: weight, height: height);
    return base
        .copyWith(
          displaySmall: role(32, FontWeight.w700, 1.15), // display
          headlineMedium: role(28, FontWeight.w700, 1.2), // greeting
          headlineSmall: role(24, FontWeight.w700, 1.25), // pageTitle
          titleLarge: role(20, FontWeight.w600, 1.3), // section
          titleMedium: role(16, FontWeight.w600, 1.4),
          titleSmall: role(14, FontWeight.w600, 1.4),
          bodyLarge: role(16, FontWeight.w400, 1.5),
          bodyMedium: role(14, FontWeight.w400, 1.5),
          bodySmall: role(12, FontWeight.w400, 1.4),
          labelLarge: role(14, FontWeight.w600, 1.35),
          labelMedium: role(12, FontWeight.w600, 1.35), // label
          labelSmall: role(11, FontWeight.w400, 1.4), // caption
        )
        .apply(bodyColor: p.text, displayColor: p.text);
  }

  static ThemeData _build(SanctuaryPalette p) {
    final scheme = colorSchemeFor(p);
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      brightness: p.brightness,
    );
    final text = _textTheme(base.textTheme, p);
    const minSize = Size(
      SanctuarySizes.touchTargetMin,
      SanctuarySizes.touchTargetMin,
    );
    return base.copyWith(
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      focusColor: p.focus.withValues(alpha: 0.18),
      textTheme: text,
      extensions: <ThemeExtension<dynamic>>[SanctuaryTheme.fromPalette(p)],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: p.text,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SanctuaryRadius.card),
          side: BorderSide(color: p.border.withValues(alpha: 0.6)),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.border, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SanctuaryRadius.medium),
          borderSide: BorderSide(color: p.outlineStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SanctuaryRadius.medium),
          borderSide: BorderSide(color: p.outlineStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SanctuaryRadius.medium),
          borderSide: BorderSide(color: p.focus, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SanctuaryRadius.medium),
          borderSide: BorderSide(color: p.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SanctuaryRadius.medium),
          borderSide: BorderSide(color: p.error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: SanctuarySpacing.md,
          vertical: SanctuarySpacing.sm,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: minSize,
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: minSize,
          shape: const StadiumBorder(),
          side: BorderSide(color: p.outlineStrong),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: minSize),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.surfaceElevated,
        height: SanctuarySizes.navItemMinHeight + SanctuarySpacing.sm,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.surfaceElevated,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SanctuaryRadius.large),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.text,
        contentTextStyle: text.bodyMedium?.copyWith(color: p.background),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SanctuaryRadius.medium),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
    );
  }
}
