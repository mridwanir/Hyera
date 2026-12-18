// app-v0.3.2 W1–W4 dan UI voice note (D9): kotak tulis gaya WhatsApp, rekam →
// Dengar ulang → kirim, izin, bubble + transkrip, jam, pemisah hari, tombol
// ke pesan terbaru. Perekam/pemutar tiruan; data sintetis.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/features/chat/attachments/attachment_models.dart';
import 'package:hyera_app/features/chat/attachments/attachment_widgets.dart';
import 'package:hyera_app/features/chat/domain/chat_entry.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';
import 'package:hyera_app/features/chat/presentation/chat_time.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';
import 'package:hyera_app/features/chat/voice/voice_models.dart';
import 'package:hyera_app/features/chat/voice/voice_player.dart';
import 'package:hyera_app/features/chat/voice/voice_recorder.dart';
import 'package:hyera_app/features/chat/voice/voice_widgets.dart';

import 'helpers/attachment_helpers.dart';
import 'helpers/seeded_chat.dart';
import 'helpers/voice_fakes.dart';

/// Merekam kiriman tanpa jaringan.
class CaptureChat extends SeededChatController {
  CaptureChat(super.seed);

  final sent = <({String text, List<PickedAttachment> files})>[];

  @override
  Future<SendResult> send(
    String text, {
    String? replyToMessageId,
    List<PickedAttachment> attachments = const [],
  }) async {
    sent.add((text: text, files: attachments));
    return SendResult.sent;
  }
}

final _now = DateTime.utc(2026, 12, 15, 10);

IconButton _btn(String tooltip) =>
    find
            .byWidgetPredicate((w) => w is IconButton && w.tooltip == tooltip)
            .evaluate()
            .single
            .widget
        as IconButton;

Finder _tip(String tooltip) => find.byTooltip(tooltip);

/// Memberi waktu pada I/O berkas sungguhan (di luar jam palsu); beberapa putaran
/// karena berhenti → ukuran → hapus berkas adalah operasi berurutan.
Future<void> _io(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await t.pump();
  }
}

/// Menaikkan/menurunkan inset keyboard sistem (F-APP-30).
Future<void> _keyboard(WidgetTester t, {required bool up}) async {
  addTearDown(t.view.resetViewInsets);
  t.view.viewInsets = FakeViewPadding(bottom: up ? 600 : 0);
  await t.pumpAndSettle();
}

void main() {
  late FakeVoiceRecorder rec;
  late FakeSettingsOpener opener;
  late CaptureChat chat;

  setUp(() {
    rec = FakeVoiceRecorder();
    opener = FakeSettingsOpener();
  });

  Future<({FakeStore store, FakePicker picker, ProviderContainer container})>
  open(
    WidgetTester t, {
    bool voiceNotes = true,
    bool attachments = true,
    List<ChatEntry>? seed,
    FakeVoicePlayer? player,
  }) {
    // Daftar kosong menampilkan EmptyView beranimasi (pumpAndSettle tak
    // selesai): isi default satu giliran.
    chat = CaptureChat(seed ?? [answered(1, 'Jawaban contoh')]);
    return openAttachmentChat(
      t,
      voiceNotes: voiceNotes,
      attachments: attachments,
      chat: () => chat,
      extraOverrides: [
        voiceRecorderProvider.overrideWithValue(rec),
        appSettingsOpenerProvider.overrideWithValue(opener),
        voicePlayerFactoryProvider.overrideWithValue(
          () => player ?? FakeVoicePlayer(),
        ),
      ],
    );
  }

  group('W4 kotak tulis gaya WhatsApp', () {
    testWidgets('kosong: lampiran + kamera di dalam kolom, mic di luar', (
      t,
    ) async {
      await open(t);
      final field = find.byType(TextField);
      for (final tip in [AttachCopy.attachFile, AttachCopy.openCamera]) {
        expect(
          find.descendant(of: field, matching: _tip(tip)),
          findsOneWidget,
          reason: tip,
        );
      }
      // Mic di luar kolom.
      expect(_tip(VoiceCopy.record), findsOneWidget);
      expect(
        find.descendant(of: field, matching: _tip(VoiceCopy.record)),
        findsNothing,
      );
      expect(_tip('Kirim'), findsNothing);
      // Area sentuh 48 dp.
      for (final tip in [
        AttachCopy.attachFile,
        AttachCopy.openCamera,
        VoiceCopy.record,
      ]) {
        final size = t.getSize(_tip(tip));
        expect(size.width, greaterThanOrEqualTo(48), reason: tip);
        expect(size.height, greaterThanOrEqualTo(48), reason: tip);
      }
    });

    testWidgets('keyboard terlihat: mic → Kirim (nonaktif); teks: kamera '
        'hilang, dikosongkan: kamera kembali', (t) async {
      await open(t);
      await t.tap(find.byType(TextField));
      await _keyboard(t, up: true);
      expect(_tip(VoiceCopy.record), findsNothing);
      expect(_btn('Kirim').onPressed, isNull);
      expect(_tip(AttachCopy.openCamera), findsOneWidget);

      await t.enterText(find.byType(TextField), 'halo');
      await t.pumpAndSettle();
      expect(_tip(AttachCopy.openCamera), findsNothing);
      expect(_tip(AttachCopy.attachFile), findsOneWidget);
      expect(_btn('Kirim').onPressed, isNotNull);

      await t.enterText(find.byType(TextField), '');
      await t.pumpAndSettle();
      expect(_tip(AttachCopy.openCamera), findsOneWidget);
      expect(_btn('Kirim').onPressed, isNull);
    });

    testWidgets('F-APP-30: fokus tanpa keyboard (Back) → kembali mic, fokus '
        'dilepas', (t) async {
      await open(t);
      await t.tap(find.byType(TextField));
      await _keyboard(t, up: true);
      expect(_tip(VoiceCopy.record), findsNothing);
      expect(_btn('Kirim').onPressed, isNull);

      // Back Android: keyboard turun.
      await _keyboard(t, up: false);
      expect(_tip(VoiceCopy.record), findsOneWidget);
      expect(_tip('Kirim'), findsNothing);
      expect(FocusManager.instance.primaryFocus?.hasPrimaryFocus, isTrue);
      final field = t.widget<TextField>(find.byType(TextField));
      expect(field.focusNode?.hasFocus, isFalse);
    });

    testWidgets('F-APP-30: keyboard turun tetapi ada teks → tetap Kirim', (
      t,
    ) async {
      await open(t);
      await t.tap(find.byType(TextField));
      await _keyboard(t, up: true);
      await t.enterText(find.byType(TextField), 'halo');
      await t.pumpAndSettle();
      await _keyboard(t, up: false);
      expect(_tip(VoiceCopy.record), findsNothing);
      expect(_btn('Kirim').onPressed, isNotNull);
    });

    testWidgets('F-APP-30: keyboard turun tetapi baki terisi → tetap Kirim', (
      t,
    ) async {
      final env = await open(t);
      await t.tap(find.byType(TextField));
      await _keyboard(t, up: true);
      env.picker.file = raw('a.pdf');
      await t.tap(_tip(AttachCopy.attachFile));
      await t.pumpAndSettle();
      await t.tap(find.text('Berkas'));
      await t.pumpAndSettle();
      await _keyboard(t, up: false);
      expect(_tip(VoiceCopy.record), findsNothing);
      expect(_btn('Kirim').onPressed, isNotNull);
    });

    testWidgets('tanpa fokus tetapi ada teks: Kirim, bukan mic', (t) async {
      await open(t);
      await t.enterText(find.byType(TextField), 'draf');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      expect(_tip(VoiceCopy.record), findsNothing);
      expect(_btn('Kirim').onPressed, isNotNull);
    });

    testWidgets('baki terisi: tombol kanan Kirim aktif, mic tidak tampil', (
      t,
    ) async {
      final env = await open(t);
      env.picker.file = raw('a.pdf');
      await t.tap(_tip(AttachCopy.attachFile));
      await t.pumpAndSettle();
      await t.tap(find.text('Berkas'));
      await t.pumpAndSettle();
      expect(_tip(VoiceCopy.record), findsNothing);
      expect(_btn('Kirim').onPressed, isNotNull);
    });

    testWidgets('voice_notes=false: tidak ada mic (bukan nonaktif)', (t) async {
      await open(t, voiceNotes: false);
      expect(_tip(VoiceCopy.record), findsNothing);
      expect(_tip('Kirim'), findsOneWidget);
    });

    testWidgets('attachments=false: tanpa ikon lampiran/kamera', (t) async {
      await open(t, attachments: false);
      expect(_tip(AttachCopy.attachFile), findsNothing);
      expect(_tip(AttachCopy.openCamera), findsNothing);
      expect(_tip(VoiceCopy.record), findsOneWidget);
    });

    testWidgets('kamera: langsung kamera sistem (tanpa sheet)', (t) async {
      final env = await open(t);
      env.picker.photo = raw('foto.jpg');
      await t.tap(_tip(AttachCopy.openCamera));
      await t.pumpAndSettle();
      expect(find.text(AttachCopy.gallery), findsNothing); // tidak ada sheet
      expect(find.byType(AttachmentTrayView), findsOneWidget);
    });

    testWidgets('mic nonaktif saat ada pesan aktif', (t) async {
      await open(
        t,
        seed: [
          ChatEntry(
            clientMessageId: 'm1',
            text: 'Sedang berjalan',
            status: ChatEntryStatus.running,
            createdAt: _now,
          ),
        ],
      );
      expect(_btn(VoiceCopy.record).onPressed, isNull);
    });
  });

  group('D9 rekam → Dengar ulang → kirim', () {
    testWidgets('ketuk mulai, ketuk berhenti, dengar ulang, kirim sendiri', (
      t,
    ) async {
      await open(t);
      await t.enterText(find.byType(TextField), 'draf tetap');
      await t.enterText(find.byType(TextField), '');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();

      await t.tap(_tip(VoiceCopy.record));
      await t.pump();
      await t.pump();
      expect(find.byType(VoiceRecorderBar), findsOneWidget);
      expect(find.byType(TextField), findsNothing); // bar menggantikan baris
      await t.pump(const Duration(seconds: 3));
      expect(find.textContaining('Merekam 0:03 / 2:00'), findsOneWidget);

      await t.tap(find.byTooltip(VoiceCopy.finish));
      await _io(t);
      await t.pumpAndSettle();
      expect(find.byType(VoiceReviewBar), findsOneWidget);
      expect(find.text('0:03'), findsOneWidget);
      expect(chat.sent, isEmpty); // belum terkirim

      await t.tap(find.byTooltip(VoiceCopy.send));
      await t.pumpAndSettle();
      expect(chat.sent, hasLength(1));
      final item = chat.sent.single;
      expect(item.text, '');
      expect(item.files, hasLength(1));
      expect(item.files.single.isVoice, isTrue);
      expect(item.files.single.mime, 'audio/mp4');
      expect(item.files.single.durationMs, 3000);
      expect(find.byType(TextField), findsOneWidget); // kotak tulis kembali
    });

    testWidgets('Hapus di Dengar ulang: kembali ke kotak tulis', (t) async {
      await open(t);
      await t.tap(_tip(VoiceCopy.record));
      await t.pump();
      await t.pump();
      await t.pump(const Duration(seconds: 2));
      await t.tap(find.byTooltip(VoiceCopy.finish));
      await _io(t);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(VoiceCopy.delete));
      await _io(t);
      await t.pumpAndSettle();
      expect(find.byType(VoiceReviewBar), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect(chat.sent, isEmpty);
    });

    testWidgets('✕ Batal saat merekam: tidak ada yang tersimpan', (t) async {
      await open(t);
      await t.tap(_tip(VoiceCopy.record));
      await t.pump();
      await t.pump();
      await t.tap(find.byTooltip(VoiceCopy.cancel));
      await _io(t);
      await t.pumpAndSettle();
      expect(find.byType(VoiceRecorderBar), findsNothing);
      expect(find.byType(VoiceReviewBar), findsNothing);
      expect(rec.cancels, 1);
    });

    testWidgets('< 1 detik: "Rekaman terlalu singkat"', (t) async {
      await open(t);
      await t.tap(_tip(VoiceCopy.record));
      await t.pump();
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.byTooltip(VoiceCopy.finish));
      await _io(t);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(VoiceCopy.tooShort), findsOneWidget);
      expect(find.byType(VoiceReviewBar), findsNothing);
    });

    testWidgets('1:50 → "10 detik lagi" diumumkan', (t) async {
      await open(t);
      await t.tap(_tip(VoiceCopy.record));
      await t.pump();
      await t.pump();
      expect(find.text(VoiceCopy.tenSecondsLeft), findsNothing);
      await t.pump(const Duration(seconds: 111));
      expect(find.text(VoiceCopy.tenSecondsLeft), findsOneWidget);
      await t.tap(find.byTooltip(VoiceCopy.cancel));
      await _io(t);
    });

    testWidgets('terputus: Dengar ulang + "Rekaman terhenti"', (t) async {
      await open(t);
      await t.tap(_tip(VoiceCopy.record));
      await t.pump();
      await t.pump();
      await t.pump(const Duration(seconds: 3));
      rec.interrupt();
      await t.pump();
      await _io(t);
      await t.pumpAndSettle();
      expect(find.byType(VoiceReviewBar), findsOneWidget);
      expect(find.text(VoiceCopy.stopped), findsOneWidget);
    });

    testWidgets('gelombang tampil hanya setelah ada amplitudo', (t) async {
      final wave = find.byWidgetPredicate(
        (w) =>
            w is CustomPaint &&
            w.painter.runtimeType.toString() == '_WavePainter',
      );
      await open(t);
      await t.tap(_tip(VoiceCopy.record));
      await t.pump();
      await t.pump();
      expect(
        find.descendant(of: find.byType(VoiceRecorderBar), matching: wave),
        findsNothing,
      );
      rec.level(0.6);
      await _io(t);
      expect(
        find.descendant(of: find.byType(VoiceRecorderBar), matching: wave),
        findsOneWidget,
      );
      await t.tap(find.byTooltip(VoiceCopy.cancel));
      await _io(t);
    });

    testWidgets('Dengar ulang: putar/jeda lewat pemutar lokal', (t) async {
      final player = FakeVoicePlayer();
      await open(t, player: player);
      await t.tap(_tip(VoiceCopy.record));
      await t.pump();
      await t.pump();
      await t.pump(const Duration(seconds: 2));
      await t.tap(find.byTooltip(VoiceCopy.finish));
      await _io(t);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(VoiceCopy.play));
      await t.pumpAndSettle();
      expect(player.isPlaying, isTrue);
      expect(player.loaded, endsWith(VoiceLimits.fileName));
      await t.tap(find.byTooltip(VoiceCopy.pause));
      await t.pumpAndSettle();
      expect(player.isPlaying, isFalse);
    });

    testWidgets('izin belum ada: penjelasan → Lanjut → ditolak: SnackBar', (
      t,
    ) async {
      rec
        ..granted = false
        ..request = MicPermission.denied;
      await open(t);
      await t.tap(_tip(VoiceCopy.record));
      await t.pumpAndSettle();
      expect(find.text(VoiceCopy.explainTitle), findsOneWidget);
      expect(rec.starts, isEmpty); // dialog sistem belum diminta
      await t.tap(find.text(VoiceCopy.explainContinue));
      await t.pumpAndSettle();
      expect(find.text(VoiceCopy.permissionNeeded), findsOneWidget);
      expect(find.byType(VoiceRecorderBar), findsNothing);
    });

    testWidgets('penjelasan dibatalkan: tidak ada yang terjadi', (t) async {
      rec.granted = false;
      await open(t);
      await t.tap(_tip(VoiceCopy.record));
      await t.pumpAndSettle();
      await t.tap(find.text(VoiceCopy.cancel));
      await t.pumpAndSettle();
      expect(find.byType(VoiceRecorderBar), findsNothing);
      expect(rec.starts, isEmpty);
    });

    testWidgets('ditolak permanen: sheet "Buka Pengaturan HP" + jalur manual', (
      t,
    ) async {
      rec
        ..granted = false
        ..request = MicPermission.permanentlyDenied;
      await open(t);
      await t.tap(_tip(VoiceCopy.record));
      await t.pumpAndSettle();
      await t.tap(find.text(VoiceCopy.explainContinue));
      await t.pumpAndSettle();
      expect(find.text(VoiceCopy.settingsTitle), findsOneWidget);
      await t.tap(find.text(VoiceCopy.settingsOpen));
      await t.pumpAndSettle();
      expect(opener.opened, 1);
      // Sisi native belum bisa membuka Pengaturan: jalur manual ditampilkan.
      expect(find.text(VoiceCopy.settingsManual), findsOneWidget);
    });

    testWidgets('mikrofon direbut: pesan jujur, tetap di kotak tulis', (
      t,
    ) async {
      rec.startFails = true;
      await open(t);
      await t.tap(_tip(VoiceCopy.record));
      await t.pumpAndSettle();
      expect(find.text(VoiceCopy.micUnavailable), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });
  });

  group('V5 bubble dan transkrip', () {
    ChatEntry voiceEntry({
      String? transcript,
      String? localPath,
      bool isVoice = false,
      int? durationMs = 7000,
    }) => ChatEntry(
      clientMessageId: 'v1',
      text: '',
      status: ChatEntryStatus.done,
      createdAt: _now,
      fromHistory: localPath == null,
      attachments: [
        ChatAttachment(
          name: 'Pesan suara.m4a',
          size: 2048,
          kind: AttachmentKind.audio,
          mime: 'audio/mp4',
          durationMs: durationMs,
          transcript: transcript,
          localPath: localPath,
          isVoice: isVoice,
          uploadKey: localPath == null ? null : 'k1',
        ),
      ],
    );

    testWidgets('riwayat: "Voice note · m:ss" tanpa putar; transkrip + Salin', (
      t,
    ) async {
      final copied = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await open(t, seed: [voiceEntry(transcript: 'jeruk biru')]);
      expect(find.text('Voice note · 0:07'), findsOneWidget);
      expect(find.text('Transkrip: jeruk biru'), findsOneWidget);
      expect(_tip(VoiceCopy.play), findsNothing);
      expect(find.byTooltip(VoiceCopy.play), findsNothing);
      await t.tap(_tip(VoiceCopy.copyTranscript));
      await t.pump();
      expect(copied, ['jeruk biru']);
    });

    testWidgets('riwayat tanpa durasi: "Voice note"; tanpa transkrip', (
      t,
    ) async {
      await open(t, seed: [voiceEntry(durationMs: null)]);
      expect(find.text('Voice note'), findsOneWidget);
      expect(find.textContaining('Transkrip'), findsNothing);
    });

    testWidgets('salinan lokal ada: tombol putar; teks "Pesan suara" tidak '
        'ganda', (t) async {
      final dir = Directory.systemTemp.createTempSync('hyera_voice_ui');
      final file = File('${dir.path}/Pesan suara.m4a')
        ..writeAsBytesSync(List.filled(64, 1));
      addTearDown(() => dir.deleteSync(recursive: true));
      final player = FakeVoicePlayer();
      await open(
        t,
        player: player,
        seed: [voiceEntry(localPath: file.path, isVoice: true)],
      );
      await t.tap(find.byTooltip(VoiceCopy.play));
      await t.pumpAndSettle();
      expect(player.isPlaying, isTrue);
      expect(find.text('Pesan suara'), findsNothing);
    });

    testWidgets('label semantik: "Voice note, durasi 0:07"', (t) async {
      final handle = t.ensureSemantics();
      await open(t, seed: [voiceEntry()]);
      expect(
        find.bySemanticsLabel(RegExp('^Voice note, durasi 0:07')),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('W1 jam di bubble', () {
    testWidgets('pesan user dan jawaban HYERA memuat jam; sending tanpa jam', (
      t,
    ) async {
      final sent = DateTime(2026, 12, 15, 9, 5);
      final reply = DateTime(2026, 12, 15, 9, 6);
      await open(
        t,
        seed: [
          ChatEntry(
            clientMessageId: 'a',
            text: 'Halo',
            status: ChatEntryStatus.done,
            createdAt: sent,
            replyText: 'Halo juga',
            replyAt: reply,
            assistantMessageId: 'as1',
            messageId: 'u1',
            jobId: 'j1',
          ),
          ChatEntry(
            clientMessageId: 'b',
            text: 'Baru dikirim',
            status: ChatEntryStatus.sending,
            createdAt: DateTime(2026, 12, 15, 9, 7),
          ),
        ],
      );
      expect(find.text('09.05'), findsOneWidget);
      expect(find.text('09.06'), findsOneWidget);
      expect(find.text('09.07'), findsNothing); // masih sending
    });

    testWidgets('label semantik bubble memuat jam', (t) async {
      final handle = t.ensureSemantics();
      await open(
        t,
        seed: [
          ChatEntry(
            clientMessageId: 'a',
            text: 'Halo',
            status: ChatEntryStatus.done,
            createdAt: DateTime(2026, 12, 15, 9, 5),
            messageId: 'u1',
          ),
        ],
      );
      expect(
        find.bySemanticsLabel(RegExp('^$userMessageSemantics, pukul 09\\.05')),
        findsOneWidget,
      );
      handle.dispose();
    });

    test('formatClock: HH.mm dua digit', () {
      expect(formatClock(DateTime(2026, 1, 1, 0, 3)), '00.03');
      expect(formatClock(DateTime(2026, 1, 1, 23, 59)), '23.59');
    });
  });

  group('W2 pemisah hari', () {
    test('dayLabel: Hari ini, Kemarin, nama hari 2–6 hari, tanggal', () {
      final now = DateTime(2026, 12, 15, 10); // Selasa
      expect(dayLabel(DateTime(2026, 12, 15, 0, 1), now), 'Hari ini');
      expect(dayLabel(DateTime(2026, 12, 14, 23, 59), now), 'Kemarin');
      expect(dayLabel(DateTime(2026, 12, 13), now), 'Minggu');
      expect(dayLabel(DateTime(2026, 12, 9), now), 'Rabu');
      expect(dayLabel(DateTime(2026, 12, 8), now), '8 Des'); // 7 hari lalu
      expect(dayLabel(DateTime(2026, 11, 20), now), '20 Nov');
      expect(dayLabel(DateTime(2025, 12, 14), now), '14 Des 2025');
      expect(
        sameDay(DateTime(2026, 12, 15, 1), DateTime(2026, 12, 15, 23)),
        isTrue,
      );
      expect(
        sameDay(DateTime(2026, 12, 15, 23), DateTime(2026, 12, 16, 0, 1)),
        isFalse,
      );
    });

    testWidgets('chip di antara pesan beda hari, satu per hari', (t) async {
      final nowLocal = _now.toLocal();
      DateTime ago(int days, [int hour = 9]) =>
          DateTime(nowLocal.year, nowLocal.month, nowLocal.day - days, hour);
      ChatEntry e(String id, DateTime at) => ChatEntry(
        clientMessageId: id,
        text: 'pesan $id',
        status: ChatEntryStatus.done,
        createdAt: at,
        messageId: id,
      );
      await open(
        t,
        seed: [
          e('a', ago(1)),
          e('b', ago(1, 11)),
          e('c', DateTime(nowLocal.year, nowLocal.month, nowLocal.day, 0, 1)),
        ],
      );
      expect(find.byType(DayDivider), findsNWidgets(2));
      expect(find.text('Kemarin'), findsOneWidget);
      expect(find.text('Hari ini'), findsOneWidget);
      expect(
        t.getTopLeft(find.text('Kemarin')).dy,
        lessThan(t.getTopLeft(find.text('pesan a')).dy),
      );
    });

    testWidgets('tanpa waktu di riwayat: tanpa pemisah', (t) async {
      await open(
        t,
        seed: [
          const ChatEntry(
            clientMessageId: 'a',
            text: 'tanpa waktu',
            status: ChatEntryStatus.done,
            messageId: 'a',
          ),
        ],
      );
      expect(find.byType(DayDivider), findsNothing);
    });
  });

  group('W3 tombol ke pesan terbaru', () {
    List<ChatEntry> many() => [
      for (var i = 0; i < 40; i++)
        ChatEntry(
          clientMessageId: 'm$i',
          text: 'Pertanyaan $i',
          status: ChatEntryStatus.done,
          messageId: 'u$i',
          jobId: 'j$i',
          replyText: 'Jawaban sintetis nomor $i yang cukup panjang.',
          assistantMessageId: 'a$i',
        ),
    ];

    ScrollToLatestButton button(WidgetTester t) =>
        t.widget<ScrollToLatestButton>(find.byType(ScrollToLatestButton));

    ScrollPosition pos(WidgetTester t) =>
        t.state<ScrollableState>(find.byType(Scrollable).first).position;

    testWidgets('di dasar: tersembunyi; jauh (> satu layar): muncul tanpa '
        'badge; ketuk → ke dasar', (t) async {
      await open(t, seed: many());
      await t.pumpAndSettle();
      expect(button(t).visible, isFalse);

      final view = pos(t).viewportDimension;
      pos(t).jumpTo(pos(t).maxScrollExtent - view - 400);
      await t.pumpAndSettle();
      expect(button(t).visible, isTrue);
      expect(button(t).unseen, 0);
      expect(find.byKey(const ValueKey('scroll-to-latest')), findsOneWidget);
      final size = t.getSize(find.byType(ScrollToLatestButton));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));

      await t.tap(find.byKey(const ValueKey('scroll-to-latest')));
      await t.pumpAndSettle();
      expect(pos(t).pixels, pos(t).maxScrollExtent);
      expect(button(t).visible, isFalse);
    });

    testWidgets('kurang dari satu layar dari dasar: tidak muncul', (t) async {
      await open(t, seed: many());
      await t.pumpAndSettle();
      final view = pos(t).viewportDimension;
      pos(t).jumpTo(pos(t).maxScrollExtent - view * 0.5);
      await t.pumpAndSettle();
      expect(button(t).visible, isFalse);
    });

    testWidgets('label semantik "Ke pesan terbaru" dan tombol lama tiada', (
      t,
    ) async {
      final handle = t.ensureSemantics();
      await open(t, seed: many());
      await t.pumpAndSettle();
      pos(t).jumpTo(0);
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel(NewMessagesCopy.label), findsOneWidget);
      expect(find.text('Pesan baru'), findsNothing); // pill D4 sudah diganti
      handle.dispose();
    });

    test('semantik badge', () {
      expect(NewMessagesCopy.semantics(0), 'Ke pesan terbaru');
      expect(NewMessagesCopy.semantics(1), 'Ke pesan terbaru, 1 pesan baru');
      expect(NewMessagesCopy.semantics(3), 'Ke pesan terbaru, 3 pesan baru');
    });
  });
}
