import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/backend/repository_providers.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_mode_provider.dart';
import '../core/widgets/state_views.dart';
import 'router.dart';

/// Root widget HYERA App.
class HyeraApp extends ConsumerWidget {
  const HyeraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final themeMode = ref.watch(themeModeProvider);
    if (!config.isValid) {
      // Konfigurasi build ditolak (mis. base URL http://): aplikasi tidak
      // membuat client jaringan sama sekali.
      return MaterialApp(
        title: 'HYERA',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeMode,
        home: Scaffold(
          body: ErrorView(
            title: 'Konfigurasi build tidak valid',
            message: config.configError!,
          ),
        ),
      );
    }
    return MaterialApp.router(
      title: 'HYERA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
