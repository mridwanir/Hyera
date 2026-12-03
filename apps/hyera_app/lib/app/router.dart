import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/session/session_controller.dart';
import '../core/widgets/app_shell.dart';
import '../core/widgets/not_found_screen.dart';
import '../core/widgets/state_views.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/pairing/presentation/pairing_screen.dart';
import '../features/pairing/presentation/qr_scan_screen.dart';
import '../features/settings/presentation/settings_screen.dart';

abstract final class AppRoutes {
  static const start = '/start';
  static const pairing = '/pairing';
  static const pairingScan = '/pairing/scan';
  static const home = '/';
  static const chat = '/chat';
  static const settings = '/settings';
}

/// Tujuan redirect berdasarkan status sesi: tanpa token → Pairing; dengan
/// token → Home. `null` berarti tetap di lokasi sekarang.
String? sessionRedirect(SessionStatus status, String location) {
  final onPairing = location.startsWith(AppRoutes.pairing);
  final onStart = location == AppRoutes.start;
  return switch (status) {
    SessionStatus.loading => onStart ? null : AppRoutes.start,
    SessionStatus.signedOut => onPairing ? null : AppRoutes.pairing,
    SessionStatus.signedIn => onPairing || onStart ? AppRoutes.home : null,
  };
}

/// Router aplikasi. Tiga cabang (Home/Chat/Settings) hanya untuk sesi
/// aktif; rute tak dikenal ke [NotFoundScreen].
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<SessionStatus>(
    ref.read(sessionProvider).status,
  );
  ref
    ..listen(
      sessionProvider.select((s) => s.status),
      (_, next) => refresh.value = next,
    )
    ..onDispose(refresh.dispose);
  final router = GoRouter(
    initialLocation: AppRoutes.start,
    refreshListenable: refresh,
    redirect: (_, state) =>
        sessionRedirect(refresh.value, state.matchedLocation),
    errorBuilder: (_, _) => const NotFoundScreen(),
    routes: [
      GoRoute(
        path: AppRoutes.start,
        builder: (_, _) =>
            const Scaffold(body: LoadingView(label: 'Memeriksa sesi…')),
      ),
      GoRoute(
        path: AppRoutes.pairing,
        builder: (_, _) => const PairingScreen(),
        routes: [
          GoRoute(path: 'scan', builder: (_, _) => const QrScanScreen()),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.chat,
                builder: (_, _) => const ChatScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (_, _) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
