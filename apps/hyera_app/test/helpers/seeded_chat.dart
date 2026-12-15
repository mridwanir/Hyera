import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/chat/domain/chat_entry.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';

import 'test_overrides.dart';

/// Controller dengan daftar pesan tetap (data sintetis), tanpa jaringan.
class SeededChatController extends ChatController {
  SeededChatController(this.seed);

  final List<ChatEntry> seed;

  @override
  List<ChatEntry> build() {
    super.build();
    return seed;
  }

  @override
  Future<void> loadHistory() async {}
}

/// Satu giliran selesai dengan jawaban [reply].
ChatEntry answered(
  int n,
  String reply, {
  String question = 'Pertanyaan contoh',
  String? sourceStatus = 'ok',
  bool partial = false,
}) => ChatEntry(
  clientMessageId: 'msg-seed-$n',
  text: question,
  status: ChatEntryStatus.done,
  messageId: 'user-seed-$n',
  jobId: 'job-seed-$n',
  replyText: reply,
  assistantMessageId: 'asst-seed-$n',
  sourceStatus: sourceStatus,
  partial: partial,
);

/// Membuka App di Chat dengan isi [entries].
Future<TestBackend> openSeededChat(
  WidgetTester tester,
  List<ChatEntry> entries,
) async {
  final backend = TestBackend(now: () => DateTime.utc(2026, 12, 12, 10));
  await tester.runAsync(backend.signIn);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...backend.overrides,
        chatControllerProvider.overrideWith(
          () => SeededChatController(entries),
        ),
      ],
      child: const HyeraApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(NavKeys.chat));
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
  });
  return backend;
}
