import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/widgets/app_shell.dart';

/// Pindah tab seperti pengguna. Sejak app-v0.2.0 (R8) Chat di HP tidak
/// punya kapsul navigasi: keluar dari Chat lewat ← "Kembali ke Beranda".
Future<void> goToTab(WidgetTester tester, String label) async {
  final back = find.byTooltip(chatBackToHomeLabel);
  if (label != 'Chat' && back.evaluate().isNotEmpty) {
    await tester.tap(back);
    await tester.pumpAndSettle();
    if (label == 'Beranda') return;
  }
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}
