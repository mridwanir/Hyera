import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_tokens.dart';
import '../theme/sanctuary_theme.dart';
import 'sanctuary_background.dart';

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Indeks cabang (urutan sama dengan `router.dart`).
const homeBranchIndex = 0;
const chatBranchIndex = 1;

const _destinations = [
  _Destination('Beranda', Icons.home_outlined, Icons.home),
  _Destination('Chat', Icons.chat_bubble_outline, Icons.chat_bubble),
  _Destination('Pengaturan', Icons.settings_outlined, Icons.settings),
];

/// Kerangka navigasi responsif Pure Sanctuary: kapsul `NavigationBar`
/// mengambang di HP, `NavigationRail` di layar lebar (>=
/// [AppSizes.wideLayoutBreakpoint]). Perilaku cabang tidak berubah
/// (`goBranch` + state cabang dipertahankan oleh `StatefulShellRoute`).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onSelect(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final wide =
        MediaQuery.sizeOf(context).width >= AppSizes.wideLayoutBreakpoint;
    if (wide) {
      return Scaffold(
        body: SanctuaryBackground(
          clouds: false,
          child: Row(
            children: [
              NavigationRail(
                backgroundColor: Colors.transparent,
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _onSelect,
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final d in _destinations)
                    NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: Text(d.label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: navigationShell),
            ],
          ),
        ),
      );
    }
    // Keyboard terbuka: kapsul disembunyikan agar tidak menumpuk di atas
    // keyboard; tinggi dicadangkan lagi saat keyboard menutup.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    // R8 "Chat layar penuh": di HP, Chat tanpa kapsul navigasi; back
    // Android kembali ke Beranda (bukan keluar App). State cabang Chat
    // (draf, posisi, job) tetap karena `indexedStack`.
    final inChat = navigationShell.currentIndex == chatBranchIndex;
    return PopScope(
      canPop: !inChat,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && inChat) _onSelect(homeBranchIndex);
      },
      // Predictive back (Android 13+, default di targetSdk 36): navigator
      // cabang yang baru dibuat melapor "tidak bisa menangani back" dan
      // laporan itu menimpa PopScope di atas, sehingga back keluar App.
      // Di Chat laporan semacam itu diganti "App menangani back".
      child: NotificationListener<NavigationNotification>(
        onNotification: (notification) {
          if (!inChat || notification.canHandlePop) return false;
          const NavigationNotification(canHandlePop: true).dispatch(context);
          return true;
        },
        child: Scaffold(
          body: SanctuaryBackground(
            clouds: false,
            child: Column(
              children: [
                Expanded(child: navigationShell),
                if (!keyboardOpen && !inChat)
                  _FloatingNav(
                    selectedIndex: navigationShell.currentIndex,
                    onSelect: _onSelect,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// `ChatBackButton` (R8): ← 48×48 di kiri header Chat, hanya di HP
/// (< [AppSizes.wideLayoutBreakpoint]) saat kapsul navigasi disembunyikan.
/// Ketuk → Beranda. `null` bila tidak perlu (layar lebar / di luar shell).
Widget? chatBackButton(BuildContext context) {
  final wide =
      MediaQuery.sizeOf(context).width >= AppSizes.wideLayoutBreakpoint;
  final shell = StatefulNavigationShell.maybeOf(context);
  if (wide || shell == null) return null;
  return IconButton(
    tooltip: chatBackToHomeLabel,
    style: IconButton.styleFrom(
      minimumSize: const Size(
        SanctuarySizes.touchTargetMin,
        SanctuarySizes.touchTargetMin,
      ),
    ),
    icon: const Icon(Icons.arrow_back),
    onPressed: () => shell.goBranch(homeBranchIndex),
  );
}

/// Copy `appV02.backToHome`.
const chatBackToHomeLabel = 'Kembali ke Beranda';

/// Kapsul navigasi: Material [NavigationBar] di dalam permukaan berpadding,
/// radius 32, inset horizontal 20, mengikuti safe area bawah.
class _FloatingNav extends StatelessWidget {
  const _FloatingNav({required this.selectedIndex, required this.onSelect});

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final sanctuary = SanctuaryTheme.of(context);
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(SanctuaryRadius.navigation);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: SanctuarySpacing.xs),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SanctuarySizes.navInset,
          SanctuarySpacing.xs,
          SanctuarySizes.navInset,
          SanctuarySpacing.sm,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: sanctuary.cardShadow,
              ),
              child: Material(
                color: scheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: radius,
                  side: BorderSide(color: sanctuary.glassBorder),
                ),
                clipBehavior: Clip.antiAlias,
                child: NavigationBar(
                  backgroundColor: Colors.transparent,
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onSelect,
                  destinations: [
                    for (final d in _destinations)
                      NavigationDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: d.label,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Membatasi lebar konten di layar lebar dan memberi padding standar.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
        child: child,
      ),
    );
  }
}
