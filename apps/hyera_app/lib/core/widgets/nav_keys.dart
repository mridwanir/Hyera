import 'package:flutter/foundation.dart';

/// Kunci stabil tujuan navigasi. Test mencari lewat kunci ini, bukan lewat
/// teks, supaya perubahan label tidak memutus alur.
abstract final class NavKeys {
  static const home = ValueKey('nav-home');
  static const planner = ValueKey('nav-planner');

  /// Item "Chat" (shell lama) atau tombol tengah "HYERA" (Aurora).
  static const chat = ValueKey('nav-chat');
  static const activity = ValueKey('nav-activity');
  static const more = ValueKey('nav-more');

  /// Item kapsul (shell lama) atau baris di More (Aurora).
  static const settings = ValueKey('nav-settings');

  /// ← di Chat dan di layar detail.
  static const back = ValueKey('nav-back');

  /// Tombol menu drawer di header Chat.
  static const menu = ValueKey('nav-menu');

  /// Tombol "Lanjutkan di Chat" di Home.
  static const homeContinue = ValueKey('home-continue');
}
