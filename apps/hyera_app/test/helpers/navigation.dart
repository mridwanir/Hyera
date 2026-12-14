import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';

enum NavTarget { home, chat, settings }

/// Pindah tujuan seperti pengguna. Chat (R8) dan layar detail tidak punya
/// kapsul navigasi: keluar lewat ← lebih dulu.
Future<void> goTo(WidgetTester tester, NavTarget target) async {
  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  if (target == NavTarget.chat) {
    final chat = find.byKey(NavKeys.chat);
    if (chat.evaluate().isNotEmpty) await tap(chat);
    return;
  }
  final back = find.byKey(NavKeys.back);
  if (back.evaluate().isNotEmpty) await tap(back);
  if (target == NavTarget.home) {
    await tap(find.byKey(NavKeys.home));
    return;
  }
  if (find.byKey(NavKeys.settings).evaluate().isEmpty) {
    await tap(find.byKey(NavKeys.more));
  }
  await tap(find.byKey(NavKeys.settings));
}
