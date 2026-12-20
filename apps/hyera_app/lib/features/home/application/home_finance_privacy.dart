import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_controller.dart';

/// Status mata kartu Keuangan di Home (H2', app-v0.4.1). `true` = tersamar.
///
/// Terpisah dari `financeHiddenProvider` (Finance ↔ Detail): membuka angka di
/// Home tidak membuka angka di Finance, dan sebaliknya. **Hanya di memori.**
/// Kembali tersamar saat owner keluar dari Home (pindah tab atau rute), App
/// meninggalkan foreground, dan status sesi berubah (login, logout, `401`).
class HomeFinancePrivacyNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.listen(sessionProvider.select((s) => s.status), (_, _) => state = true);
    return true;
  }

  void reveal() => state = false;

  void conceal() => state = true;
}

final homeFinanceHiddenProvider =
    NotifierProvider<HomeFinancePrivacyNotifier, bool>(
      HomeFinancePrivacyNotifier.new,
    );
