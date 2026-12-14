import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_tokens.dart';
import '../theme/sanctuary_theme.dart';
import 'aurora_copy.dart';
import 'hyera_icons.dart';
import 'nav_keys.dart';
import 'sanctuary_background.dart';

class _Destination {
  const _Destination(this.label, this.icon, this.key);

  final String label;
  final HyeraIconData icon;
  final Key key;
}

/// Indeks cabang (urutan sama dengan `router.dart`).
const homeBranchIndex = 0;
const chatBranchIndex = 1;

const _destinations = [
  _Destination('Beranda', HyeraIcons.home, NavKeys.home),
  _Destination('Chat', HyeraIcons.chat, NavKeys.chat),
  _Destination('Pengaturan', HyeraIcons.settings, NavKeys.settings),
];

/// Kerangka navigasi responsif Pure Sanctuary: kapsul [SanctuaryNavBar]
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
                      icon: HyeraIcon(d.icon),
                      label: Text(d.label, key: d.key),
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
                  SanctuaryNavBar(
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

/// Dipasang oleh shell Aurora agar header Chat tahu cara keluar ke layar
/// asal.
class AuroraScope extends InheritedWidget {
  const AuroraScope({super.key, required this.exitChat, required super.child});

  final VoidCallback exitChat;

  static AuroraScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuroraScope>();

  @override
  bool updateShouldNotify(AuroraScope old) => false;
}

/// `ChatBackButton` (R8): ← 48×48 di kiri header Chat, hanya di HP
/// (< [AppSizes.wideLayoutBreakpoint]) saat kapsul navigasi disembunyikan.
/// Ketuk → Beranda. `null` bila tidak perlu (layar lebar / di luar shell).
Widget? chatBackButton(BuildContext context) {
  final wide =
      MediaQuery.sizeOf(context).width >= AppSizes.wideLayoutBreakpoint;
  final aurora = AuroraScope.maybeOf(context);
  if (aurora != null) {
    // Aurora: kembali ke layar asal.
    if (wide) return null;
    return IconButton(
      key: NavKeys.back,
      tooltip: AuroraCopy.back,
      style: IconButton.styleFrom(
        minimumSize: const Size(
          SanctuarySizes.touchTargetMin,
          SanctuarySizes.touchTargetMin,
        ),
      ),
      icon: const HyeraIcon(HyeraIcons.back),
      onPressed: aurora.exitChat,
    );
  }
  final shell = StatefulNavigationShell.maybeOf(context);
  if (wide || shell == null) return null;
  return IconButton(
    key: NavKeys.back,
    tooltip: chatBackToHomeLabel,
    style: IconButton.styleFrom(
      minimumSize: const Size(
        SanctuarySizes.touchTargetMin,
        SanctuarySizes.touchTargetMin,
      ),
    ),
    icon: const HyeraIcon(HyeraIcons.back),
    onPressed: () => shell.goBranch(homeBranchIndex),
  );
}

/// Copy `appV02.backToHome`.
const chatBackToHomeLabel = 'Kembali ke Beranda';

/// Kapsul navigasi sesuai prototype v0.2 (`.nav`): tiap tujuan berupa ikon di
/// atas label, dan seluruh tujuan terpilih diberi latar `surfaceElevated`.
/// `NavigationBar` Material hanya bisa mewarnai belakang ikon, sehingga tidak
/// dipakai.
class SanctuaryNavBar extends StatelessWidget {
  const SanctuaryNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
  });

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
          SanctuarySpacing.xxs,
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
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(SanctuarySpacing.xxs),
                  // Label dibatasi 1,3× (sama dengan `NavigationBar`) agar
                  // "Pengaturan" tidak terpotong di tengah kata.
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.3,
                    child: Row(
                      children: [
                        for (final (i, d) in _destinations.indexed)
                          Expanded(
                            child: _NavItem(
                              destination: d,
                              index: i,
                              selected: i == selectedIndex,
                              onTap: () => onSelect(i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final _Destination destination;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected ? scheme.onSurface : scheme.onSurfaceVariant;
    final radius = BorderRadius.circular(28);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      hint: MaterialLocalizations.of(
        context,
      ).tabLabel(tabIndex: index + 1, tabCount: _destinations.length),
      child: Material(
        key: destination.key,
        color: selected ? scheme.surfaceContainerHighest : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: SanctuarySpacing.xxs,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  HyeraIcon(destination.icon, size: 22, color: color),
                  const SizedBox(height: 2),
                  Text(
                    destination.label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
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
