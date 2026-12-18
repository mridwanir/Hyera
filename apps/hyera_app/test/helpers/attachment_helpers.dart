import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/chat/attachments/attachment_models.dart';
import 'package:hyera_app/features/chat/attachments/attachment_picker.dart';
import 'package:hyera_app/features/chat/attachments/attachment_store.dart';
import 'package:hyera_app/features/chat/attachments/attachment_tray.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';
import 'package:hyera_app/features/chat/presentation/chat_screen.dart';

import 'seeded_chat.dart';
import 'test_overrides.dart';

/// Store tiruan: jenis dari nama (sintetis), tanpa menyentuh disk.
class FakeStore extends AttachmentStore {
  FakeStore() : super();

  final deleted = <String>[];

  @override
  Future<VettedPicks> vet(List<RawPick> picks, UploadLimits limits) async {
    final accepted = <PickedAttachment>[];
    final rejected = <RejectedPick>[];
    for (final p in picks) {
      if (p.size > limits.maxUploadBytes) {
        rejected.add(RejectedPick(p.name, RejectReason.tooLarge));
        continue;
      }
      final ext = p.name.split('.').last;
      final (kind, mime) = switch (ext) {
        'jpg' => (AttachmentKind.image, 'image/jpeg'),
        'heic' => (AttachmentKind.image, 'image/heic'),
        'pdf' => (AttachmentKind.pdf, 'application/pdf'),
        'm4a' => (AttachmentKind.audio, 'audio/mp4'),
        _ => (null, ''),
      };
      if (kind == null) {
        rejected.add(RejectedPick(p.name, RejectReason.unsupported));
        continue;
      }
      accepted.add(
        PickedAttachment(
          id: 'id-${p.name}',
          name: p.name,
          mime: mime,
          size: p.size,
          kind: kind,
          path: '/tidak/ada/${p.name}', // gambar jatuh ke ikon (errorBuilder)
        ),
      );
    }
    return VettedPicks(accepted, rejected);
  }

  @override
  Future<void> delete(String path) async => deleted.add(path);

  @override
  Future<void> deleteAll(Iterable<PickedAttachment> items) async {
    for (final i in items) {
      deleted.add(i.path);
    }
  }

  @override
  Future<void> sweepAll() async {}
}

class FakePicker implements AttachmentPicker {
  bool deny = false;
  RawPick? photo;
  List<RawPick> photos = const [];
  RawPick? file;

  @override
  Future<RawPick?> takePhoto() async {
    if (deny) throw const PickerPermissionDenied();
    return photo;
  }

  @override
  Future<List<RawPick>> pickPhotos({required int limit}) async => photos;

  @override
  Future<RawPick?> pickFile() async => file;
}

RawPick raw(String name, [int size = 2048]) =>
    RawPick(path: '/plugin/$name', name: name, size: size);

/// Controller berisi entri tetap yang mencatat Batal/Kembalikan.
class RecordingChat extends SeededChatController {
  RecordingChat(super.seed);

  final calls = <String>[];

  @override
  Future<void> cancelUpload(String clientMessageId) async =>
      calls.add('cancelUpload:$clientMessageId');

  @override
  Future<void> returnToComposer(String clientMessageId) async =>
      calls.add('return:$clientMessageId');
}

Future<({FakeStore store, FakePicker picker, ProviderContainer container})>
openAttachmentChat(
  WidgetTester tester, {
  bool attachments = true,
  bool voiceNotes = false,
  ChatController Function()? chat,
  List<Override> extraOverrides = const [],
}) async {
  final backend = TestBackend(
    attachments: attachments,
    voiceNotes: voiceNotes,
    now: () => DateTime.utc(2026, 12, 15, 10),
  );
  await tester.runAsync(backend.signIn);
  final store = FakeStore();
  final picker = FakePicker();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...backend.overrides,
        attachmentStoreProvider.overrideWithValue(store),
        attachmentPickerProvider.overrideWithValue(picker),
        if (chat != null) chatControllerProvider.overrideWith(chat),
        ...extraOverrides,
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
  return (
    store: store,
    picker: picker,
    container: ProviderScope.containerOf(
      tester.element(find.byType(ChatScreen)),
    ),
  );
}
