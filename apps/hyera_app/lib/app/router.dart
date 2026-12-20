import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/aurora_flag.dart';
import '../core/session/session_controller.dart';
import '../core/widgets/app_shell.dart';
import '../core/widgets/aurora_shell.dart';
import '../core/widgets/not_found_screen.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/finance/presentation/portfolio_screen.dart';
import '../features/home/presentation/aurora_home_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/overview/presentation/activity_screen.dart';
import '../features/overview/presentation/module_screen.dart';
import '../features/overview/presentation/more_screen.dart';
import '../features/overview/presentation/planner_screen.dart';
import '../features/pairing/presentation/pairing_screen.dart';
import '../features/pairing/presentation/qr_scan_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/start/presentation/start_screen.dart';

abstract final class AppRoutes {
  static const start = '/start';
  static const pairing = '/pairing';
  static const pairingScan = '/pairing/scan';
  static const home = '/';
  static const chat = '/chat';
  static const settings = '/settings';

  // Shell Aurora.
  static const planner = '/planner';
  static const activity = '/activity';
  static const more = '/more';
  static const finance = '/finance';
  static const financePortfolio = '/finance/portfolio';
  static const knowledge = '/knowledge';
  static const goals = '/goals';
  static const history = '/history';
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

/// Router aplikasi. Shell hanya untuk sesi aktif; rute tak dikenal ke [NotFoundScreen].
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
  final aurora = ref.watch(auroraShellProvider);
  final router = GoRouter(
    initialLocation: AppRoutes.start,
    refreshListenable: refresh,
    redirect: (_, state) =>
        sessionRedirect(refresh.value, state.matchedLocation),
    errorBuilder: (_, _) => const NotFoundScreen(),
    routes: [
      GoRoute(path: AppRoutes.start, builder: (_, _) => const StartScreen()),
      GoRoute(
        path: AppRoutes.pairing,
        builder: (_, _) => const PairingScreen(),
        routes: [
          GoRoute(path: 'scan', builder: (_, _) => const QrScanScreen()),
        ],
      ),
      if (aurora) ..._auroraRoutes() else _legacyShell(),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _branch(String path, Widget screen) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => screen)],
);

/// Shell lama (`HYERA_AURORA=false`).
RouteBase _legacyShell() => StatefulShellRoute.indexedStack(
  builder: (_, _, shell) => AppShell(navigationShell: shell),
  branches: [
    _branch(AppRoutes.home, const HomeScreen()),
    _branch(AppRoutes.chat, const ChatScreen()),
    _branch(AppRoutes.settings, const SettingsScreen()),
  ],
);

/// Shell lima tujuan + layar detail di atasnya (tanpa nav).
List<RouteBase> _auroraRoutes() => [
  StatefulShellRoute.indexedStack(
    builder: (_, _, shell) => AuroraShell(navigationShell: shell),
    // Urutan sama dengan slot nav; Chat = `auroraChatBranch`.
    branches: [
      _branch(AppRoutes.home, const AuroraHomeScreen()),
      _branch(AppRoutes.planner, const PlannerScreen()),
      _branch(AppRoutes.chat, const ChatScreen()),
      _branch(AppRoutes.activity, const ActivityScreen()),
      _branch(AppRoutes.more, const MoreScreen()),
    ],
  ),
  for (final (path, screen) in const [
    (AppRoutes.settings, SettingsScreen()),
    (AppRoutes.financePortfolio, PortfolioScreen()),
    (AppRoutes.finance, ModuleScreen(AppModule.finance)),
    (AppRoutes.knowledge, ModuleScreen(AppModule.knowledge)),
    (AppRoutes.goals, ModuleScreen(AppModule.goals)),
    (AppRoutes.history, ModuleScreen(AppModule.history)),
  ])
    GoRoute(
      path: path,
      builder: (_, _) => DetailFrame(child: screen),
    ),
];
