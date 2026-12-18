// app-v0.3.2 V1–V4: perekam (ketuk mulai/berhenti, batas, terputus, izin),
// Dengar ulang, penyerahan ke pesan. Perekam tiruan; tanpa mikrofon asli.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/features/chat/attachments/attachment_tray.dart';
import 'package:hyera_app/features/chat/voice/voice_controller.dart';
import 'package:hyera_app/features/chat/voice/voice_models.dart';
import 'package:hyera_app/features/chat/voice/voice_recorder.dart';
import 'package:record/record.dart' show AudioRecorder;

import 'helpers/attachment_helpers.dart';
import 'helpers/voice_fakes.dart';

void main() {
  late FakeVoiceRecorder rec;
  late FakeStore store;
  late ProviderContainer container;

  VoiceController ctl() => container.read(voiceControllerProvider.notifier);
  VoiceState state() => container.read(voiceControllerProvider);

  setUp(() {
    rec = FakeVoiceRecorder();
    store = FakeStore();
    container = ProviderContainer(
      overrides: [
        voiceRecorderProvider.overrideWithValue(rec),
        attachmentStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(() {
      container.dispose();
      for (final p in rec.starts) {
        try {
          File(p).parent.deleteSync(recursive: true);
        } on FileSystemException {
          // sudah dihapus
        }
      }
    });
  });

  /// Memberi waktu pada I/O berkas sungguhan (di luar jam palsu).
  Future<void> io(WidgetTester t) =>
      t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));

  group('V1 rekam', () {
    testWidgets('ketuk mulai, ketuk berhenti → Dengar ulang m4a', (t) async {
      expect(state().phase, VoicePhase.idle);
      final started = await ctl().start();
      expect(started, VoiceStartResult.started);
      expect(state().recording, isTrue);
      expect(rec.starts.single, endsWith('/${VoiceLimits.fileName}'));
      expect(VoiceLimits.mime, 'audio/mp4');

      await t.pump(const Duration(seconds: 3));
      expect(state().elapsedMs, 3000);
      final result = await t.runAsync(ctl().stop);
      expect(result, VoiceStopResult.review);
      expect(state().inReview, isTrue);
      expect(state().draft!.durationMs, 3000);
      expect(state().draft!.size, 2048);
      expect(state().notice, isNull);
    });

    testWidgets('gelombang hanya dari amplitudo nyata', (t) async {
      await ctl().start();
      expect(state().levels, isEmpty);
      rec.level(0.4);
      rec.level(0.9);
      await t.pump();
      expect(state().levels, [0.4, 0.9]);
      await t.runAsync(ctl().cancel);
    });

    testWidgets('< 1 detik dibuang: "Rekaman terlalu singkat"', (t) async {
      await ctl().start();
      await t.pump(const Duration(milliseconds: 500));
      final path = rec.starts.single;
      final result = await t.runAsync(ctl().stop);
      expect(result, VoiceStopResult.tooShort);
      expect(state().phase, VoicePhase.idle);
      expect(File(path).existsSync(), isFalse);
    });

    testWidgets('1:50 diumumkan; 2:00 berhenti otomatis, tidak terkirim', (
      t,
    ) async {
      await ctl().start();
      await t.pump(const Duration(seconds: 109));
      expect(state().warned, isFalse);
      await t.pump(const Duration(seconds: 1, milliseconds: 100));
      expect(state().warned, isTrue);
      expect(state().recording, isTrue);
      await t.pump(const Duration(seconds: 10));
      await io(t);
      await t.pump();
      expect(state().inReview, isTrue);
      expect(state().draft!.durationMs, VoiceLimits.maxDurationMs);
      expect(state().notice, VoiceCopy.reachedMax);
      // Dengar ulang dulu: tidak ada pesan terkirim, berkas masih ada.
      expect(File(state().draft!.path).existsSync(), isTrue);
    });

    testWidgets(
      'terputus (telepon / mikrofon direbut): simpan + "Rekaman terhenti"',
      (t) async {
        await ctl().start();
        await t.pump(const Duration(seconds: 4));
        rec.interrupt();
        await t.pump();
        await io(t);
        await t.pump();
        expect(state().inReview, isTrue);
        expect(state().draft!.durationMs, 4000);
        expect(state().draft!.interrupted, isTrue);
        expect(state().notice, VoiceCopy.stopped);
      },
    );

    testWidgets('App ke belakang (interrupt) menyimpan bagian terekam', (
      t,
    ) async {
      await ctl().start();
      await t.pump(const Duration(seconds: 2));
      await t.runAsync(ctl().interrupt);
      expect(state().inReview, isTrue);
      expect(state().notice, VoiceCopy.stopped);
    });

    testWidgets('interrupt saat tidak merekam tidak berbuat apa pun', (
      t,
    ) async {
      await t.runAsync(ctl().interrupt);
      expect(state().phase, VoicePhase.idle);
    });

    testWidgets('✕ Batal membuang berkas', (t) async {
      await ctl().start();
      await t.pump(const Duration(seconds: 2));
      final path = rec.starts.single;
      await t.runAsync(ctl().cancel);
      expect(state().phase, VoicePhase.idle);
      expect(rec.cancels, 1);
      expect(File(path).existsSync(), isFalse);
    });

    testWidgets('mikrofon tak bisa dipakai → unavailable, tetap idle', (
      t,
    ) async {
      rec.startFails = true;
      final r = await ctl().start();
      expect(r, VoiceStartResult.unavailable);
      expect(state().phase, VoicePhase.idle);
    });
  });

  group('V2 izin', () {
    testWidgets('ditolak → denied; tidak merekam', (t) async {
      rec
        ..granted = false
        ..request = MicPermission.denied;
      final r = await ctl().start();
      expect(r, VoiceStartResult.denied);
      expect(rec.starts, isEmpty);
      expect(state().phase, VoicePhase.idle);
    });

    testWidgets('ditolak permanen → permanentlyDenied', (t) async {
      rec
        ..granted = false
        ..request = MicPermission.permanentlyDenied;
      final r = await ctl().start();
      expect(r, VoiceStartResult.permanentlyDenied);
      expect(rec.starts, isEmpty);
    });

    test(
      'heuristik: false yang kembali cepat = tanpa dialog = permanen',
      () async {
        final now = DateTime(2026);
        final fast = _FakeAudioRecorder(denied: true);
        final r1 = RecordPackageRecorder(recorder: fast, now: () => now);
        expect(await r1.requestPermission(), MicPermission.permanentlyDenied);

        var tick = 0;
        final slow = RecordPackageRecorder(
          recorder: _FakeAudioRecorder(denied: true),
          now: () => DateTime(2026).add(Duration(seconds: 3 * tick++)),
        );
        expect(await slow.requestPermission(), MicPermission.denied);
      },
    );
  });

  group('V3/V4 Dengar ulang dan kirim', () {
    testWidgets('Hapus di Dengar ulang membuang berkas', (t) async {
      await ctl().start();
      await t.pump(const Duration(seconds: 2));
      await t.runAsync(ctl().stop);
      final path = state().draft!.path;
      await t.runAsync(ctl().discard);
      expect(state().phase, VoicePhase.idle);
      expect(File(path).existsSync(), isFalse);
    });

    testWidgets('takeForSend: lampiran audio/mp4 + durasi, berkas ikut pesan', (
      t,
    ) async {
      await ctl().start();
      await t.pump(const Duration(seconds: 7));
      await t.runAsync(ctl().stop);
      final path = state().draft!.path;
      final item = ctl().takeForSend()!;
      expect(item.isVoice, isTrue);
      expect(item.kind, AttachmentKind.audio);
      expect(item.mime, 'audio/mp4');
      expect(item.durationMs, 7000);
      expect(item.path, path);
      expect(state().phase, VoicePhase.idle);
      expect(File(path).existsSync(), isTrue); // dihapus setelah 202
    });

    testWidgets('takeForSend tanpa Dengar ulang → null', (t) async {
      expect(ctl().takeForSend(), isNull);
    });

    testWidgets('restore (Batal saat unggah) kembali ke Dengar ulang', (
      t,
    ) async {
      await ctl().start();
      await t.pump(const Duration(seconds: 5));
      await t.runAsync(ctl().stop);
      final item = ctl().takeForSend()!;
      await t.runAsync(() => ctl().restore(item));
      expect(state().inReview, isTrue);
      expect(state().draft!.durationMs, 5000);
    });

    test('type: voice hanya untuk 1 rekaman mic; Berkas tetap attachment', () {
      const text = SubmitMessageRequest(clientMessageId: 'a', text: 'hai');
      expect(text.type, 'text');
      const voice = SubmitMessageRequest(
        clientMessageId: 'a',
        text: '',
        attachmentIds: ['u1'],
        voice: true,
      );
      expect(voice.type, 'voice');
      const file = SubmitMessageRequest(
        clientMessageId: 'a',
        text: '',
        attachmentIds: ['u1'],
      );
      expect(file.type, 'attachment');
      const two = SubmitMessageRequest(
        clientMessageId: 'a',
        text: '',
        attachmentIds: ['u1', 'u2'],
        voice: true,
      );
      expect(two.type, 'attachment');
    });

    test('format durasi m:ss', () {
      expect(formatVoiceDuration(0), '0:00');
      expect(formatVoiceDuration(7400), '0:07');
      expect(formatVoiceDuration(110000), '1:50');
      expect(formatVoiceDuration(120000), '2:00');
      expect(VoiceCopy.bubbleTitle(7000), 'Voice note · 0:07');
      expect(VoiceCopy.bubbleTitle(null), 'Voice note');
    });
  });
}

/// `AudioRecorder` tiruan: hanya `hasPermission` yang dipakai heuristik izin.
class _FakeAudioRecorder implements AudioRecorder {
  _FakeAudioRecorder({required this.denied});

  final bool denied;

  @override
  Future<bool> hasPermission({bool request = true}) async => !denied;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
