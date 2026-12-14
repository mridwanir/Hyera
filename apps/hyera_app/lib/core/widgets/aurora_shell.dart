import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../theme/app_tokens.dart';
import '../theme/sanctuary_theme.dart';
import 'app_shell.dart';
import 'aurora_copy.dart';
import 'hyera_icons.dart';
import 'nav_keys.dart';
import 'sanctuary_background.dart';

/// Indeks cabang shell Aurora (urutan sama dengan slot nav dan `router.dart`).
const auroraHomeBranch = 0;
const auroraChatBranch = 2;

class _Tab {
  const _Tab(this.label, this.icon, this.key);

  final String label;
  final HyeraIconData icon;
  final Key key;
}

const _tabs = [
  _Tab(AuroraCopy.home, HyeraIcons.home, NavKeys.home),
  _Tab(AuroraCopy.planner, HyeraIcons.planner, NavKeys.planner),
  _Tab(AuroraCopy.hyera, HyeraIcons.spark, NavKeys.chat),
  _Tab(AuroraCopy.activity, HyeraIcons.activity, NavKeys.activity),
  _Tab(AuroraCopy.more, HyeraIcons.more, NavKeys.more),
];

/// Shell lima tujuan `app-design-v2.0`. Chat adalah cabang tersembunyi
/// (pola B kajian kelayakan): draf, posisi baca, kutipan, dan job bertahan
/// saat keluar-masuk karena cabangnya tidak pernah dibuang.
class AuroraShell extends StatefulWidget {
  const AuroraShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<AuroraShell> createState() => _AuroraShellState();
}

class _AuroraShellState extends State<AuroraShell> {
  /// Tujuan akar yang terlihat saat Chat dibuka; tanpa asal → Home.
  int _origin = auroraHomeBranch;

  int get _index => widget.navigationShell.currentIndex;

  void _select(int index) =>
      widget.navigationShell.goBranch(index, initialLocation: index == _index);

  void _exitChat() => _select(_origin);

  @override
  Widget build(BuildContext context) {
    final index = _index;
    if (index != auroraChatBranch) _origin = index;
    final wide =
        MediaQuery.sizeOf(context).width >= AppSizes.wideLayoutBreakpoint;
    final onHome = index == auroraHomeBranch;
    // Keyboard terbuka: kapsul disembunyikan.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final Widget body = wide
        ? Row(
            children: [
              AuroraRail(selectedIndex: index, onSelect: _select),
              const VerticalDivider(width: 1),
              Expanded(child: widget.navigationShell),
            ],
          )
        : Column(
            children: [
              Expanded(child: widget.navigationShell),
              if (!keyboardOpen && index != auroraChatBranch)
                HyeraNavBar(selectedIndex: index, onSelect: _select),
            ],
          );
    // Back: Chat → layar asal; tujuan akar lain → Home; Home → keluar.
    return PopScope(
      canPop: onHome,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || onHome) return;
        index == auroraChatBranch ? _exitChat() : _select(auroraHomeBranch);
      },
      // F-APP-24 (predictive back): navigator cabang melapor "tidak bisa
      // menangani back" dan menimpa PopScope di atas. Di luar Home laporan
      // itu diganti "App menangani back".
      child: NotificationListener<NavigationNotification>(
        onNotification: (notification) {
          if (_index == auroraHomeBranch || notification.canHandlePop) {
            return false;
          }
          const NavigationNotification(canHandlePop: true).dispatch(context);
          return true;
        },
        child: AuroraScope(
          exitChat: _exitChat,
          child: Scaffold(
            body: SanctuaryBackground(clouds: false, child: body),
          ),
        ),
      ),
    );
  }
}

/// Kapsul lima slot. Tombol tengah HYERA menonjol dan tidak pernah
/// berstatus "terpilih".
class HyeraNavBar extends StatelessWidget {
  const HyeraNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  /// Tonjolan tombol tengah di atas kapsul.
  static const protrusion = 20.0;

  @override
  Widget build(BuildContext context) {
    final sanctuary = SanctuaryTheme.of(context);
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(SanctuaryRadius.navigation);
    final inset = MediaQuery.sizeOf(context).width < 360
        ? SanctuarySpacing.sm
        : SanctuarySizes.navInset;
    Widget item(int i) => Expanded(
      child: _NavItem(
        tab: _tabs[i],
        index: i,
        selected: i == selectedIndex,
        onTap: () => onSelect(i),
      ),
    );
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: SanctuarySpacing.xs),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          inset,
          SanctuarySpacing.xxs,
          inset,
          SanctuarySpacing.sm,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Stack(
                children: [
                  Positioned.fill(
                    top: protrusion,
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
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(SanctuarySpacing.xxs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        item(0),
                        item(1),
                        _CenterButton(onTap: () => onSelect(auroraChatBranch)),
                        item(3),
                        item(4),
                      ],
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

/// Label satu baris; diperkecil bila tidak muat (TalkBack tetap membaca nama
/// penuh).
class _NavLabel extends StatelessWidget {
  const _NavLabel(this.text, {required this.color, required this.bold});

  final String text;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      text,
      maxLines: 1,
      softWrap: false,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: color,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final _Tab tab;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.onSurface : scheme.onSurfaceVariant;
    final radius = BorderRadius.circular(28);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      hint: MaterialLocalizations.of(
        context,
      ).tabLabel(tabIndex: index + 1, tabCount: _tabs.length),
      child: Material(
        key: tab.key,
        color: selected ? scheme.surfaceContainerHighest : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SanctuarySizes.navItemMinHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: SanctuarySpacing.xxs,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  HyeraIcon(tab.icon, size: 22, color: color),
                  const SizedBox(height: 2),
                  _NavLabel(tab.label, color: color, bold: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CenterButton extends StatelessWidget {
  const _CenterButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      button: true,
      label: AuroraCopy.hyeraSemantics,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        key: NavKeys.chat,
        borderRadius: BorderRadius.circular(SanctuarySizes.navCentral / 2),
        onTap: onTap,
        child: SizedBox(
          width: SanctuarySizes.navCentral,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                  boxShadow: SanctuaryTheme.of(context).cardShadow,
                ),
                child: SizedBox.square(
                  dimension: SanctuarySizes.navCentral,
                  child: Center(
                    child: HyeraIcon(
                      HyeraIcons.spark,
                      size: 28,
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              _NavLabel(AuroraCopy.hyera, color: scheme.onSurface, bold: true),
              const SizedBox(height: SanctuarySpacing.xxs),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rail layar lebar (≥ 840): lima tujuan yang sama.
class AuroraRail extends StatelessWidget {
  const AuroraRail({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
  });

  final int? selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    // Layar pendek / teks besar: rail bisa digulir.
    builder: (context, constraints) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: IntrinsicHeight(
          child: NavigationRail(
            backgroundColor: Colors.transparent,
            selectedIndex: selectedIndex,
            onDestinationSelected: onSelect,
            labelType: NavigationRailLabelType.all,
            destinations: [
              for (final tab in _tabs)
                NavigationRailDestination(
                  icon: HyeraIcon(tab.icon),
                  label: Text(tab.label, key: tab.key),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// ← layar detail: kembali ke layar pembukanya (More, atau Chat lewat
/// drawer).
class DetailBackButton extends StatelessWidget {
  const DetailBackButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    key: NavKeys.back,
    tooltip: AuroraCopy.back,
    icon: const HyeraIcon(HyeraIcons.back),
    onPressed: () =>
        context.canPop() ? context.pop() : context.go(AppRoutes.more),
  );
}

/// Bingkai layar detail di atas shell: tanpa kapsul nav; di layar lebar rail
/// digambar sendiri supaya detail tetap tampil di sampingnya.
class DetailFrame extends StatelessWidget {
  const DetailFrame({super.key, required this.child});

  final Widget child;

  static const _paths = [
    AppRoutes.home,
    AppRoutes.planner,
    AppRoutes.chat,
    AppRoutes.activity,
    AppRoutes.more,
  ];

  @override
  Widget build(BuildContext context) {
    final wide =
        MediaQuery.sizeOf(context).width >= AppSizes.wideLayoutBreakpoint;
    return Scaffold(
      body: SanctuaryBackground(
        clouds: false,
        child: wide
            ? Row(
                children: [
                  AuroraRail(
                    selectedIndex: _paths.indexOf(AppRoutes.more),
                    onSelect: (i) => context.go(_paths[i]),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: child),
                ],
              )
            : child,
      ),
    );
  }
}
