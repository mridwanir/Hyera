// app-v0.3.2 D9: golden VoiceRecorderBar, VoiceReviewBar, VoiceNoteBubble
// (terang/gelap). Komponen berdiri sendiri; data sintetis.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/core/theme/app_theme.dart';
import 'package:hyera_app/features/chat/attachments/attachment_models.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';
import 'package:hyera_app/features/chat/voice/voice_models.dart';
import 'package:hyera_app/features/chat/voice/voice_player.dart';
import 'package:hyera_app/features/chat/voice/voice_widgets.dart';

import 'helpers/voice_fakes.dart';

void main() {
  for (final dark in [false, true]) {
    final name = dark ? 'dark' : 'light';
    testWidgets('golden voice $name', (tester) async {
      tester.view.physicalSize = const Size(720, 1500);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      const levels = [
        0.2, 0.5, 0.8, 0.4, 0.9, 0.3, 0.6, 0.7, 0.2, 0.5, 0.8, 0.4, 0.6, //
      ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            voicePlayerFactoryProvider.overrideWithValue(FakeVoicePlayer.new),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    VoiceRecorderBar(
                      elapsedMs: 52000,
                      levels: levels,
                      warned: false,
                      onCancel: () {},
                      onFinish: () {},
                    ),
                    const SizedBox(height: 16),
                    VoiceRecorderBar(
                      elapsedMs: 112000,
                      levels: levels,
                      warned: true,
                      onCancel: () {},
                      onFinish: () {},
                    ),
                    const SizedBox(height: 16),
                    VoiceReviewBar(
                      draft: const VoiceDraft(
                        path: '/tidak/ada/Pesan suara.m4a',
                        durationMs: 7000,
                        size: 2048,
                        interrupted: true,
                      ),
                      notice: VoiceCopy.stopped,
                      onDelete: () {},
                      onSend: () {},
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: UserBubble(
                        text: '',
                        time: DateTime(2026, 12, 15, 9, 5),
                        status: null,
                        attachments: const VoiceNoteBubble(
                          attachment: ChatAttachment(
                            name: 'Pesan suara.m4a',
                            size: 2048,
                            kind: AttachmentKind.audio,
                            mime: 'audio/mp4',
                            durationMs: 7000,
                            transcript: 'Jeruk biru untuk rapat besok pagi.',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/voice_$name.png'),
      );
    });
  }
}
