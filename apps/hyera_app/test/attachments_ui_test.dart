// app-v0.3.1 L2/L4 + app-v0.3.2 W4: ikon lampiran/kamera di dalam kolom,
// sheet Galeri/Berkas, baki, keputusan
// (terlalu banyak foto, campuran), bubble berlampiran, progres unggah, gagal.
// Pemilih dan store tiruan: tanpa I/O berkas di test widget.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/features/chat/attachments/attachment_models.dart';
import 'package:hyera_app/features/chat/attachments/attachment_tray.dart';
import 'package:hyera_app/features/chat/attachments/attachment_widgets.dart';
import 'package:hyera_app/features/chat/domain/chat_entry.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';

import 'helpers/attachment_helpers.dart';

/// W4: Kamera = ikon sendiri di kolom (langsung kamera); Galeri/Berkas lewat
/// sheet dari ikon lampiran.
Future<void> _chooseSource(WidgetTester tester, String label) async {
  if (label == 'Kamera') {
    await tester.tap(find.byTooltip(AttachCopy.openCamera));
    await tester.pumpAndSettle();
    return;
  }
  await tester.tap(find.byTooltip(AttachCopy.attachFile));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

IconButton _iconButton(String tooltip) =>
    find
            .byWidgetPredicate((w) => w is IconButton && w.tooltip == tooltip)
            .evaluate()
            .single
            .widget
        as IconButton;

Finder get _removeButtons => find.byWidgetPredicate(
  (w) => w is IconButton && (w.tooltip?.startsWith('Hapus ') ?? false),
);

ChatEntry _outgoing({
  required String text,
  ChatEntryStatus status = ChatEntryStatus.sending,
  List<ChatAttachment> attachments = const [],
  UploadProgress? upload,
  String? errorMessage,
  String? errorCode,
  bool canResend = false,
}) => ChatEntry(
  clientMessageId: 'msg-ui-001',
  text: text,
  status: status,
  attachments: attachments,
  upload: upload,
  errorMessage: errorMessage,
  errorCode: errorCode,
  canResend: canResend,
  createdAt: DateTime.utc(2026, 12, 15, 10),
);

const _pdfAtt = ChatAttachment(
  name: 'Laporan Contoh.pdf',
  size: 1258291,
  kind: AttachmentKind.pdf,
  mime: 'application/pdf',
);

void main() {
  group('tombol + dan sheet', () {
    testWidgets(
      'capability attachments=false: tidak ada tombol (bukan nonaktif)',
      (tester) async {
        await openAttachmentChat(tester, attachments: false);
        expect(find.byTooltip(AttachCopy.attachFile), findsNothing);
      },
    );

    testWidgets(
      'attachments=true: sheet Galeri · Berkas + batas; kamera ikon sendiri',
      (tester) async {
        await openAttachmentChat(tester);
        await tester.tap(find.byTooltip(AttachCopy.attachFile));
        await tester.pumpAndSettle();
        expect(find.text('Kamera'), findsNothing); // kini ikon di dalam kolom
        expect(find.byTooltip(AttachCopy.openCamera), findsOneWidget);
        expect(find.text('Galeri'), findsOneWidget);
        expect(find.text('Berkas'), findsOneWidget);
        // Angka dari me.limits (mock mengirim 20 MB / 5 foto).
        expect(
          find.text(
            'Satu pesan: 1 dokumen, atau sampai 5 foto, atau 1 audio. Maks 20 '
            'MB per berkas.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('tombol + tetap aktif saat menunggu balasan; Kirim nonaktif', (
      tester,
    ) async {
      await openAttachmentChat(
        tester,
        chat: () => RecordingChat([
          _outgoing(text: 'Sedang berjalan', status: ChatEntryStatus.running),
        ]),
      );
      expect(_iconButton(AttachCopy.attachFile).onPressed, isNotNull);
      expect(_iconButton('Kirim').onPressed, isNull);
    });
  });

  group('memilih dan keputusan (D8)', () {
    testWidgets('izin kamera ditolak: SnackBar penjelasan, baki tetap kosong', (
      tester,
    ) async {
      final env = await openAttachmentChat(tester);
      env.picker.deny = true;
      await _chooseSource(tester, 'Kamera');
      expect(find.text(AttachCopy.permissionBlocked), findsOneWidget);
      expect(env.container.read(attachmentTrayProvider), isEmpty);
    });

    testWidgets('batal di pemilih sistem: tidak ada perubahan', (tester) async {
      final env = await openAttachmentChat(tester);
      await _chooseSource(tester, 'Berkas');
      expect(env.container.read(attachmentTrayProvider), isEmpty);
      expect(find.byType(AttachmentTrayView), findsNothing);
    });

    testWidgets('1 PDF masuk baki: nama, ukuran, privasi, ✕ ada; Kirim aktif', (
      tester,
    ) async {
      final env = await openAttachmentChat(tester);
      env.picker.file = raw('Laporan Contoh.pdf', 1258291);
      await _chooseSource(tester, 'Berkas');
      expect(find.byType(AttachmentTrayView), findsOneWidget);
      expect(find.text('Laporan Contoh.pdf'), findsOneWidget);
      expect(find.text('PDF · 1,2 MB'), findsOneWidget);
      expect(
        find.textContaining('setelah kamu menekan Kirim. Salinannya disimpan'),
        findsOneWidget,
      );
      expect(find.byTooltip('Hapus Laporan Contoh.pdf'), findsOneWidget);
      final send = _iconButton('Kirim');
      expect(send.onPressed, isNotNull); // lampiran saja cukup untuk Kirim
    });

    testWidgets('baki penuh: + menjelaskan, tidak membuka sheet', (
      tester,
    ) async {
      final env = await openAttachmentChat(tester);
      env.picker.file = raw('a.pdf');
      await _chooseSource(tester, 'Berkas');
      await tester.tap(find.byTooltip(AttachCopy.attachFile));
      await tester.pumpAndSettle();
      expect(find.text(AttachCopy.full), findsOneWidget);
      expect(find.text('Kamera'), findsNothing);
    });

    testWidgets('✕ membuang item dan salinan lokalnya', (tester) async {
      final env = await openAttachmentChat(tester);
      env.picker.file = raw('a.pdf');
      await _chooseSource(tester, 'Berkas');
      await tester.tap(find.byTooltip('Hapus a.pdf'));
      await tester.pumpAndSettle();
      expect(find.byType(AttachmentTrayView), findsNothing);
      expect(env.store.deleted, contains('/tidak/ada/a.pdf'));
    });

    testWidgets('7 foto: sheet "Terlalu banyak foto" → Ambil 5 pertama', (
      tester,
    ) async {
      final env = await openAttachmentChat(tester);
      env.picker.photos = [for (var i = 1; i <= 7; i++) raw('f$i.jpg')];
      await _chooseSource(tester, 'Galeri');
      expect(find.text('Terlalu banyak foto'), findsOneWidget);
      expect(
        find.text('Satu pesan paling banyak 5 foto. Kamu memilih 7.'),
        findsOneWidget,
      );
      // Belum ada yang masuk, belum ada yang dibuang diam-diam.
      expect(env.container.read(attachmentTrayProvider), isEmpty);
      await tester.tap(find.text('Ambil 5 pertama'));
      await tester.pumpAndSettle();
      expect(_removeButtons, findsNWidgets(5));
      expect(find.byTooltip('Hapus f5.jpg'), findsOneWidget);
      expect(find.byTooltip('Hapus f6.jpg'), findsNothing);
      expect(env.store.deleted, hasLength(2)); // f6, f7 dibuang
    });

    testWidgets('7 foto lalu Batal: tidak ada yang masuk', (tester) async {
      final env = await openAttachmentChat(tester);
      env.picker.photos = [for (var i = 1; i <= 7; i++) raw('f$i.jpg')];
      await _chooseSource(tester, 'Galeri');
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.byType(AttachmentTrayView), findsNothing);
      expect(env.store.deleted, hasLength(7));
    });

    testWidgets('campuran: Pertahankan menjaga baki, Ganti lampiran menukar', (
      tester,
    ) async {
      final env = await openAttachmentChat(tester);
      env.picker.photos = [raw('f1.jpg'), raw('f2.jpg')];
      await _chooseSource(tester, 'Galeri');
      env.picker.file = raw('a.pdf');
      await _chooseSource(tester, 'Berkas');
      expect(find.text('Satu pesan hanya satu jenis'), findsOneWidget);
      expect(
        find.text('Dokumen, foto, dan audio dikirim di pesan terpisah.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Pertahankan'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Hapus f1.jpg'), findsOneWidget);
      expect(find.byTooltip('Hapus f2.jpg'), findsOneWidget);
      expect(find.byTooltip('Hapus a.pdf'), findsNothing);
      expect(env.store.deleted, ['/tidak/ada/a.pdf']); // pilihan baru dibuang

      await _chooseSource(tester, 'Berkas');
      await tester.tap(find.text('Ganti lampiran'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Hapus f1.jpg'), findsNothing);
      expect(find.byTooltip('Hapus a.pdf'), findsOneWidget);
    });

    testWidgets(
      'terlalu besar dan jenis tak didukung: pesan jujur, tidak masuk',
      (tester) async {
        final env = await openAttachmentChat(tester);
        env.picker.file = raw('besar.pdf', 25 * 1024 * 1024);
        await _chooseSource(tester, 'Berkas');
        expect(find.text('besar.pdf lebih dari 20 MB.'), findsOneWidget);
        env.picker.file = raw('catatan.docx');
        await _chooseSource(tester, 'Berkas');
        expect(
          find.text('HYERA App belum bisa mengirim jenis berkas ini.'),
          findsOneWidget,
        );
        expect(find.byType(AttachmentTrayView), findsNothing);
      },
    );

    testWidgets(
      'HEIC tanpa pratinjau: ikon gambar + nama, tetap bisa dikirim',
      (tester) async {
        final env = await openAttachmentChat(tester);
        env.picker.photos = [raw('IMG_0042.heic')];
        await _chooseSource(tester, 'Galeri');
        expect(find.text('IMG_0042.heic'), findsOneWidget);
        expect(find.byTooltip('Hapus IMG_0042.heic'), findsOneWidget);
      },
    );
  });

  group('bubble berlampiran dan unggah (D8)', () {
    testWidgets('mengunggah: bilah byte nyata, "2 dari 3", Batal memanggil '
        'controller', (tester) async {
      late RecordingChat chat;
      await openAttachmentChat(
        tester,
        chat: () => chat = RecordingChat([
          _outgoing(
            text: 'Foto kemarin',
            attachments: const [
              ChatAttachment(
                name: 'a.jpg',
                size: 2048,
                kind: AttachmentKind.image,
                mime: 'image/jpeg',
              ),
              ChatAttachment(
                name: 'b.jpg',
                size: 2048,
                kind: AttachmentKind.image,
                mime: 'image/jpeg',
              ),
              ChatAttachment(
                name: 'c.jpg',
                size: 2048,
                kind: AttachmentKind.image,
                mime: 'image/jpeg',
              ),
            ],
            upload: const UploadProgress(
              index: 1,
              count: 3,
              sent: 512,
              total: 2048,
            ),
          ),
        ]),
      );
      expect(find.text('Foto kemarin'), findsOneWidget);
      expect(find.text('a.jpg'), findsOneWidget);
      expect(find.textContaining('Mengunggah 2 dari 3'), findsWidgets);
      expect(find.textContaining('25%'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 0.25);
      expect(find.text('Mengirim…'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pump();
      expect(chat.calls, ['cancelUpload:msg-ui-001']);
    });

    testWidgets('lampiran saja (tanpa teks) tetap tampil sebagai bubble', (
      tester,
    ) async {
      await openAttachmentChat(
        tester,
        chat: () => RecordingChat([
          _outgoing(
            text: '',
            status: ChatEntryStatus.done,
            attachments: const [_pdfAtt],
          ).copyWith(),
        ]),
      );
      expect(find.text('Laporan Contoh.pdf'), findsOneWidget);
      expect(find.text('PDF · 1,2 MB'), findsOneWidget);
      expect(find.byType(UserBubble), findsOneWidget);
    });

    testWidgets('ditolak server: safe_message + Kembalikan ke kotak tulis, '
        'tanpa Kirim ulang', (tester) async {
      late RecordingChat chat;
      await openAttachmentChat(
        tester,
        chat: () => chat = RecordingChat([
          _outgoing(
            text: 'Tolong baca',
            status: ChatEntryStatus.error,
            attachments: const [_pdfAtt],
            errorMessage:
                'Jenis berkas tidak didukung atau isinya tidak '
                'sesuai.',
            errorCode: ApiErrorCode.unsupportedMediaType,
          ),
        ]),
      );
      expect(find.text('Gagal terkirim'), findsOneWidget);
      expect(
        find.text('Jenis berkas tidak didukung atau isinya tidak sesuai.'),
        findsOneWidget,
      );
      expect(find.text('Kirim ulang'), findsNothing);
      await tester.tap(find.text(AttachCopy.uploadReturn));
      await tester.pump();
      expect(chat.calls, ['return:msg-ui-001']);
    });

    testWidgets('410: "Lampiran sudah tidak ada. Pilih lagi.", tanpa Kirim '
        'ulang', (tester) async {
      await openAttachmentChat(
        tester,
        chat: () => RecordingChat([
          _outgoing(
            text: 'Tolong baca',
            status: ChatEntryStatus.error,
            attachments: const [_pdfAtt],
            errorMessage: attachmentGoneMessage,
            errorCode: ApiErrorCode.uploadExpired,
          ),
        ]),
      );
      expect(
        find.text('Lampiran sudah tidak ada. Pilih lagi.'),
        findsOneWidget,
      );
      expect(find.text('Kirim ulang'), findsNothing);
      expect(find.text(AttachCopy.uploadReturn), findsOneWidget);
    });

    testWidgets('jaringan gagal: Kirim ulang tersedia (key sama)', (
      tester,
    ) async {
      await openAttachmentChat(
        tester,
        chat: () => RecordingChat([
          _outgoing(
            text: '',
            status: ChatEntryStatus.error,
            attachments: const [_pdfAtt],
            errorMessage: 'Tidak dapat terhubung.',
            errorCode: ApiErrorCode.networkUnavailable,
            canResend: true,
          ),
        ]),
      );
      expect(find.text('Kirim ulang'), findsOneWidget);
      expect(find.text(AttachCopy.uploadReturn), findsNothing);
    });

    testWidgets('riwayat: nama, jenis, ukuran; tanpa thumbnail; tanpa label '
        'dobel', (tester) async {
      await openAttachmentChat(
        tester,
        chat: () => RecordingChat([
          ChatEntry(
            clientMessageId: 'srv-1',
            text: '',
            status: ChatEntryStatus.done,
            fromHistory: true,
            attachments: [
              ChatAttachment.fromServer(
                const Attachment(
                  kind: AttachmentKind.image,
                  name: 'foto.jpg',
                  size: 2048,
                  mime: 'image/jpeg',
                ),
              ),
            ],
          ),
        ]),
      );
      expect(find.text('foto.jpg'), findsOneWidget);
      expect(find.text('foto · 2 KB'), findsOneWidget);
      expect(find.textContaining('Lampiran ('), findsNothing);
      expect(
        find.byWidgetPredicate((w) => w is Image && w.width == 56),
        findsNothing,
      );
    });
  });

  group('format', () {
    test('ukuran berkas dengan koma Indonesia', () {
      expect(formatBytes(12), '12 B');
      expect(formatBytes(2048), '2 KB');
      expect(formatBytes(1258291), '1,2 MB');
      expect(formatBytes(20 * 1024 * 1024), '20 MB');
      expect(formatBytes(340 * 1024), '340 KB');
    });

    test('nama dipotong di tengah, ekstensi tetap terbaca', () {
      expect(middleEllipsis('a.pdf'), 'a.pdf');
      final cut = middleEllipsis('Laporan Keuangan Bulanan Desember 2026.pdf');
      expect(cut, endsWith('.pdf'));
      expect(cut.length, lessThanOrEqualTo(28));
      expect(cut, contains('…'));
    });
  });
}
