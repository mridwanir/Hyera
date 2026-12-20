import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/session/session_controller.dart';
import '../../home/application/home_finance_privacy.dart';

/// Status penyamaran angka Finance (D1–D3, revisi 004). `true` = tersamar.
///
/// **Hanya di memori.** Tidak pernah ditulis ke `shared_preferences`,
/// secure storage, atau berkas lain. Tersamar bawaan pada setiap sesi baru;
/// kembali tersamar saat App meninggalkan foreground ([FinancePrivacyHost])
/// dan saat status sesi berubah (login, logout, `401`).
class FinancePrivacyNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.listen(sessionProvider.select((s) => s.status), (_, _) => state = true);
    return true;
  }

  void reveal() => state = false;

  void conceal() => state = true;

  void toggle() => state = !state;
}

final financeHiddenProvider = NotifierProvider<FinancePrivacyNotifier, bool>(
  FinancePrivacyNotifier.new,
);

/// Pengamat lifecycle tunggal di akar App. Setiap keadaan selain `resumed`
/// (`inactive`, `hidden`, `paused`, `detached`) langsung menyamarkan, jadi
/// angka sudah tersamar **sebelum** snapshot Recents diambil dan tidak
/// pernah tampil otomatis saat App kembali aktif. Tanpa `FLAG_SECURE`.
class FinancePrivacyHost extends ConsumerStatefulWidget {
  const FinancePrivacyHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<FinancePrivacyHost> createState() => _FinancePrivacyHostState();
}

class _FinancePrivacyHostState extends ConsumerState<FinancePrivacyHost>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Home tetap hidup di shell saat pindah tab atau saat rute detail dibuka
    // di atasnya, jadi "keluar dari Home" dibaca dari lokasi router.
    _routerSub = ref.listenManual<GoRouter>(
      routerProvider,
      (_, next) => _attach(next),
      fireImmediately: true,
    );
  }

  ProviderSubscription<GoRouter>? _routerSub;
  GoRouter? _router;

  void _attach(GoRouter router) {
    if (identical(_router, router)) return;
    _router?.routerDelegate.removeListener(_onRoute);
    _router = router..routerDelegate.addListener(_onRoute);
  }

  void _onRoute() {
    // `state` = rute paling atas, termasuk yang di-`push` di atas Home
    // (`currentConfiguration.uri` tetap `/` untuk rute imperatif).
    final router = _router;
    if (router == null) return;
    final config = router.routerDelegate.currentConfiguration;
    // Rute tak dikenal: daftar kecocokan kosong, `state` akan melempar.
    final path = config.isEmpty ? config.uri.path : router.state.uri.path;
    if (path == AppRoutes.home) return;
    // Router bisa memberi tahu di tengah build; ubah provider sesudahnya.
    Future.microtask(() {
      if (mounted) ref.read(homeFinanceHiddenProvider.notifier).conceal();
    });
  }

  @override
  void dispose() {
    _routerSub?.close();
    _router?.routerDelegate.removeListener(_onRoute);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      ref.read(financeHiddenProvider.notifier).conceal();
      ref.read(homeFinanceHiddenProvider.notifier).conceal();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
