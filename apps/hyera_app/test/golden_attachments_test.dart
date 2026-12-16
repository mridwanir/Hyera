// Golden sintetis lampiran app-v0.3.1 (D8): baki di atas kotak tulis, bubble
// berlampiran saat mengunggah, gagal (410 dan jaringan), dan riwayat.
// Font uji Ahem. Regenerasi hanya untuk perubahan visual yang disengaja:
// `flutter test --update-goldens test/golden_attachments_test.dart`.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/features/chat/attachments/attachment_models.dart';
import 'package:hyera_app/features/chat/attachments/attachment_store.dart';
import 'package:hyera_app/features/chat/attachments/attachment_widgets.dart';
import 'package:hyera_app/features/chat/domain/chat_entry.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';

import 'helpers/attachment_helpers.dart';

ChatAttachment _att(String name, AttachmentKind kind, int size) =>
    ChatAttachment(name: name, size: size, kind: kind, mime: 'x/y');

ChatEntry _entry(
  String id,
  String text, {
  ChatEntryStatus status = ChatEntryStatus.done,
  List<ChatAttachment> attachments = const [],
  UploadProgress? upload,
  String? error,
  String? code,
  bool resend = false,
  bool history = false,
}) => ChatEntry(
  clientMessageId: id,
  text: text,
  status: status,
  attachments: attachments,
  upload: upload,
  errorMessage: error,
  errorCode: code,
  canResend: resend,
  fromHistory: history,
  createdAt: DateTime.utc(2026, 12, 15, 10),
);

void main() {
  for (final b in Brightness.values) {
    testWidgets('golden chat_attachments_tray ${b.name}', (tester) async {
      tester.view.physicalSize = const Size(720, 1560);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.platformBrightnessTestValue = b;
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        tester.view.reset();
        tester.platformDispatcher.clearPlatformBrightnessTestValue();
      });
      final env = await openAttachmentChat(tester);
      env.picker.photos = [
        for (final n in ['IMG_0042.heic', 'Foto Rapat.heic'])
          RawPick(path: '/plugin/$n', name: n, size: 2 * 1024 * 1024),
      ];
      await tester.tap(find.byTooltip(AttachCopy.attachFile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Galeri'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Tolong rangkum foto ini');
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/chat_attachments_tray_${b.name}.png'),
      );
    });

    testWidgets('golden chat_attachments_bubbles ${b.name}', (tester) async {
      tester.view.physicalSize = const Size(720, 2400);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.platformBrightnessTestValue = b;
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        tester.view.reset();
        tester.platformDispatcher.clearPlatformBrightnessTestValue();
      });
      await openAttachmentChat(
        tester,
        chat: () => RecordingChat([
          // Riwayat: tanpa thumbnail, tanpa label ganda.
          _entry(
            'srv-1',
            '',
            history: true,
            attachments: [
              _att(
                'Laporan Keuangan Bulanan Desember 2026.pdf',
                AttachmentKind.pdf,
                1258291,
              ),
            ],
          ),
          // Gagal jaringan: Kirim ulang tersedia.
          _entry(
            'msg-2',
            'Ini untuk rapat besok',
            status: ChatEntryStatus.error,
            attachments: [
              _att('rekap.xlsx', AttachmentKind.spreadsheet, 80000),
            ],
            error: 'Tidak dapat terhubung.',
            code: ApiErrorCode.networkUnavailable,
            resend: true,
          ),
          // 410: pilih lagi.
          _entry(
            'msg-3',
            'Tolong baca',
            status: ChatEntryStatus.error,
            attachments: [_att('a.pdf', AttachmentKind.pdf, 2048)],
            error: attachmentGoneMessage,
            code: ApiErrorCode.uploadExpired,
          ),
          // Mengunggah 2 dari 3.
          _entry(
            'msg-4',
            'Foto kemarin',
            status: ChatEntryStatus.sending,
            attachments: [
              _att('f1.heic', AttachmentKind.image, 2 * 1024 * 1024),
              _att('f2.heic', AttachmentKind.image, 3 * 1024 * 1024),
              _att('f3.heic', AttachmentKind.image, 1024 * 1024),
            ],
            upload: const UploadProgress(
              index: 1,
              count: 3,
              sent: 1572864,
              total: 3145728,
            ),
          ),
        ]),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/chat_attachments_bubbles_${b.name}.png'),
      );
    });
  }
}
