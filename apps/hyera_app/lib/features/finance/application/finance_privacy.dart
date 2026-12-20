import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_controller.dart';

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
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      ref.read(financeHiddenProvider.notifier).conceal();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
