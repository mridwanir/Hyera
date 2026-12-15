import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/chat/presentation/chat_screen.dart';
import 'package:hyera_app/features/overview/presentation/more_screen.dart';

enum NavTarget { home, chat, settings }

/// Pindah tujuan seperti pengguna. Chat (R8) dan layar detail tidak punya
/// kapsul navigasi: keluar dulu lewat ← (detail) atau Back sistem (Chat).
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
  if (back.evaluate().isNotEmpty) {
    await tap(back);
  } else if (find.byType(ChatScreen).evaluate().isNotEmpty) {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }
  if (target == NavTarget.home) {
    await tap(find.byKey(NavKeys.home));
    return;
  }
  if (find.byKey(NavKeys.settings).evaluate().isEmpty) {
    await tap(find.byKey(NavKeys.more));
    // Layar pendek / teks besar: baris Pengaturan ada di bawah lipatan.
    await tester.scrollUntilVisible(
      find.byKey(NavKeys.settings),
      120,
      scrollable: find
          .descendant(
            of: find.byType(MoreScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
  }
  await tap(find.byKey(NavKeys.settings));
}
