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
