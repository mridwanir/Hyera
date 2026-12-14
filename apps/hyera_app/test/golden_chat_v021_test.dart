// Golden sintetis chat app-v0.2.1 (D6, VQA-35/36): bubble user berkutipan,
// kutipan generik (pesan asli belum dimuat), dan ReplyPreviewBar di atas
// kotak tulis. Jam tetap, data mock sintetis, font uji Ahem. Regenerasi hanya
// untuk perubahan visual yang disengaja:
// `flutter test --update-goldens test/golden_chat_v021_test.dart`.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';
import 'package:hyera_app/features/chat/presentation/chat_screen.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';
import 'package:hyera_app/features/chat/presentation/reply_widgets.dart';
import 'package:hyera_app/features/home/presentation/home_screen.dart';

import 'helpers/test_overrides.dart';

void main() {
  for (final b in Brightness.values) {
    testWidgets('golden chat_reply ${b.name}', (tester) async {
      tester.view.physicalSize = const Size(720, 1560);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.platformBrightnessTestValue = b;
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        tester.view.reset();
        tester.platformDispatcher.clearPlatformBrightnessTestValue();
      });
      final backend = TestBackend(now: () => DateTime.utc(2026, 12, 7, 10));
      await tester.runAsync(backend.signIn);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...backend.overrides,
            homeClockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 9)),
          ],
          child: const HyeraApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(NavKeys.chat));
      await tester.pumpAndSettle();

      Future<void> send(String text) async {
        await tester.enterText(find.byType(TextField), text);
        await tester.pump();
        await tester.tap(find.byTooltip('Kirim'));
        await tester.pumpAndSettle();
      }

      Future<void> reply(Finder message) async {
        await tester.longPress(message);
        await tester.pumpAndSettle();
        await tester.tap(find.text(ReplyCopy.menuReply));
        await tester.pumpAndSettle();
      }

      await send('Ingatkan bayar listrik');
      await reply(find.byType(AssistantMessage));
      await send('Yang ini jadi Jumat');
      // Pesan asli tidak ada di daftar → kutipan generik.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ChatScreen)),
      );
      unawaited(
        container
            .read(chatControllerProvider.notifier)
            .send('Soal yang kemarin', replyToMessageId: 'asst-tidak-dimuat'),
      );
      await tester.pumpAndSettle();
      await reply(find.byType(AssistantMessage).first);
      await tester.enterText(find.byType(TextField), 'Draf balasan');
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(HyeraApp),
        matchesGoldenFile('goldens/chat_reply_${b.name}.png'),
      );
    });
  }
}
