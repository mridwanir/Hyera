// app-v0.3.1 L5 (D10): isi Bagikan dari aplikasi lain. Sisi Kotlin tidak
// diuji di sini (dicoba di HP); sisi Dart diuji dengan sumber tiruan dan
// MethodChannel tiruan. Tidak pernah kirim otomatis.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/session/session_controller.dart';
import 'package:hyera_app/features/chat/attachments/attachment_picker.dart';
import 'package:hyera_app/features/chat/attachments/attachment_store.dart';
import 'package:hyera_app/features/chat/attachments/attachment_tray.dart';
import 'package:hyera_app/features/chat/attachments/attachment_widgets.dart';
import 'package:hyera_app/features/chat/presentation/chat_draft.dart';
import 'package:hyera_app/features/chat/presentation/chat_screen.dart';
import 'package:hyera_app/features/share/share_intake.dart';
import 'package:hyera_app/features/share/share_source.dart';

import 'helpers/attachment_helpers.dart';
import 'helpers/test_overrides.dart';

class FakeShareSource implements ShareSource {
  FakeShareSource([this.initial = const []]);

  final List<SharePayload> initial;
  void Function(SharePayload)? _onShared;

  @override
  Future<List<SharePayload>> takePending() async => initial;

  @override
  void listen(void Function(SharePayload payload) onShared) =>
      _onShared = onShared;

  void emit(SharePayload p) => _onShared!(p);
}

/// Berkas Bagikan sungguhan di `hyera_share/<id>/f`, seperti yang ditulis
/// Kotlin, agar pembuangannya bisa dibuktikan.
class ShareFiles {
  ShareFiles() : root = Directory.systemTemp.createTempSync('hyera_share_t');

  final Directory root;
  int _n = 0;

  RawPick make(String name, {int size = 40}) {
    final dir = Directory('${root.path}/hyera_share/${_n++}')
      ..createSync(recursive: true);
    final f = File('${dir.path}/f')..writeAsBytesSync(List.filled(size, 7));
    return RawPick(path: f.path, name: name, size: size);
  }

  bool exists(RawPick p) => File(p.path).existsSync();

  void dispose() => root.deleteSync(recursive: true);
}

void main() {
  late ShareFiles files;
  setUp(() {
    files = ShareFiles();
    addTearDown(files.dispose);
  });

  group('SharePayload.fromMap (bentuk dari Kotlin)', () {
    test('isi normal', () {
      final p = SharePayload.fromMap({
        'text': 'halo https://contoh.id',
        'files': [
          {'path': '/c/f', 'name': 'a.pdf', 'size': 12},
        ],
        'tooLarge': ['besar.pdf'],
        'skipped': 2,
      });
      expect(p.text, 'halo https://contoh.id');
      expect(p.files.single.name, 'a.pdf');
      expect(p.files.single.size, 12);
      expect(p.tooLarge, ['besar.pdf']);
      expect(p.skipped, 2);
    });

    test('bentuk aneh diabaikan, bukan dipercaya', () {
      expect(SharePayload.fromMap(null).isEmpty, isTrue);
      expect(SharePayload.fromMap('x').isEmpty, isTrue);
      final p = SharePayload.fromMap({
        'text': 42,
        'files': [
          1,
          {'path': ''},
          {'name': 'tanpa-path'},
          'x',
        ],
        'tooLarge': [1, 'ok'],
        'skipped': 'banyak',
      });
      expect(p.text, isNull);
      expect(p.files, isEmpty);
      expect(p.tooLarge, ['ok']);
      expect(p.skipped, 0);
      expect(SharePayload.fromMap({'text': '   '}).isEmpty, isTrue);
    });
  });

  group('MethodChannel (satu channel dua arah)', () {
    const channel = MethodChannel('id.my.hyera/share');
    TestDefaultBinaryMessenger messenger() =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    setUp(TestWidgetsFlutterBinding.ensureInitialized);

    test('takePending: isi awal dari Kotlin', () async {
      messenger().setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'takePending');
        return [
          {
            'text': 'a',
            'files': <Object>[],
            'tooLarge': <Object>[],
            'skipped': 0,
          },
        ];
      });
      addTearDown(() => messenger().setMockMethodCallHandler(channel, null));
      final list = await MethodChannelShareSource().takePending();
      expect(list.single.text, 'a');
    });

    test(
      'tanpa plugin (bukan Android): daftar kosong, tidak melempar',
      () async {
        expect(await MethodChannelShareSource().takePending(), isEmpty);
      },
    );

    test('shared: onNewIntent diteruskan ke pendengar', () async {
      final got = <SharePayload>[];
      MethodChannelShareSource().listen(got.add);
      addTearDown(() => channel.setMethodCallHandler(null));
      await messenger().handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(
          const MethodCall('shared', {'text': 'baru'}),
        ),
        (_) {},
      );
      expect(got.single.text, 'baru');
    });
  });

  group('ShareIntake', () {
    Future<ProviderContainer> start(
      TestBackend backend,
      FakeShareSource source,
    ) async {
      final c = ProviderContainer(
        overrides: [
          ...backend.overrides,
          shareSourceProvider.overrideWithValue(source),
        ],
      );
      addTearDown(c.dispose);
      c.read(sessionProvider); // memuat sesi
      c.read(shareIntakeProvider); // mulai menerima
      return c;
    }

    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 80));

    test(
      'sesi aktif: teks dan berkas menunggu Chat; berkas belum disentuh',
      () async {
        final backend = TestBackend(attachments: true);
        await backend.signIn();
        final f = files.make('a.pdf');
        final c = await start(
          backend,
          FakeShareSource([
            SharePayload(text: 'ringkas ini', files: [f]),
          ]),
        );
        await settle();
        final pending = c.read(shareIntakeProvider)!;
        expect(pending.text, 'ringkas ini');
        expect(pending.files.single.path, f.path);
        expect(files.exists(f), isTrue);
        expect(backend.repo.storedMessageCount, 0); // tidak kirim otomatis
        // Diambil sekali.
        expect(c.read(shareIntakeProvider.notifier).take(), isNotNull);
        expect(c.read(shareIntakeProvider), isNull);
      },
    );

    test(
      'belum pairing: ditolak, berkas DIBUANG, Pairing diberi tahu',
      () async {
        final backend = TestBackend(attachments: true); // tanpa signIn
        final f = files.make('rahasia.pdf');
        final c = await start(
          backend,
          FakeShareSource([
            SharePayload(text: 'pribadi', files: [f]),
          ]),
        );
        await settle();
        expect(c.read(sessionProvider).status, SessionStatus.signedOut);
        expect(c.read(shareIntakeProvider), isNull); // tidak disimpan
        expect(files.exists(f), isFalse);
        expect(Directory(f.path).parent.existsSync(), isFalse);
        expect(c.read(sessionProvider).notice, AttachCopy.sharePairFirst);
      },
    );

    test(
      'Bagikan tiba sesudah Dart siap (onNewIntent) juga diproses',
      () async {
        final backend = TestBackend(attachments: true);
        await backend.signIn();
        final source = FakeShareSource();
        final c = await start(backend, source);
        await settle();
        source.emit(const SharePayload(text: 'susulan'));
        await settle();
        expect(c.read(shareIntakeProvider)!.text, 'susulan');
      },
    );

    test(
      'server belum menerima berkas: berkas dibuang, teks tetap, pesan jujur',
      () async {
        final backend = TestBackend(); // attachments: false
        await backend.signIn();
        final f = files.make('a.pdf');
        final c = await start(
          backend,
          FakeShareSource([
            SharePayload(text: 'tautan', files: [f]),
          ]),
        );
        await settle();
        final p = c.read(shareIntakeProvider)!;
        expect(p.text, 'tautan');
        expect(p.files, isEmpty);
        expect(p.messages, [AttachCopy.shareNoFiles]);
        expect(files.exists(f), isFalse);
      },
    );

    test('berkas lewat 20 MB (dihentikan Kotlin): nama dilaporkan', () async {
      final backend = TestBackend(attachments: true);
      await backend.signIn();
      final c = await start(
        backend,
        FakeShareSource(const [
          SharePayload(tooLarge: ['besar.pdf']),
        ]),
      );
      await settle();
      expect(c.read(shareIntakeProvider)!.messages, [
        'besar.pdf lebih dari 20 MB.',
      ]);
    });

    test('dua Bagikan berturut-turut digabung, tidak saling menimpa', () async {
      final backend = TestBackend(attachments: true);
      await backend.signIn();
      final a = files.make('a.jpg');
      final b = files.make('b.jpg');
      final c = await start(
        backend,
        FakeShareSource([
          SharePayload(text: 'satu', files: [a]),
          SharePayload(text: 'dua', files: [b]),
        ]),
      );
      await settle();
      final p = c.read(shareIntakeProvider)!;
      expect(p.text, 'satu\n\ndua');
      expect(p.files, hasLength(2));
    });
  });

  group('Chat menyiapkan isi Bagikan (tidak kirim)', () {
    Future<
      ({
        FakeShareSource source,
        FakeStore store,
        ProviderContainer container,
        TestBackend backend,
      })
    >
    open(
      WidgetTester tester, {
      bool attachments = true,
      bool signIn = true,
      List<SharePayload> initial = const [],
    }) async {
      final backend = TestBackend(
        attachments: attachments,
        now: () => DateTime.utc(2026, 12, 15, 10),
      );
      if (signIn) await tester.runAsync(backend.signIn);
      final source = FakeShareSource(initial);
      final store = FakeStore();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...backend.overrides,
            shareSourceProvider.overrideWithValue(source),
            attachmentStoreProvider.overrideWithValue(store),
            attachmentPickerProvider.overrideWithValue(FakePicker()),
          ],
          child: const HyeraApp(),
        ),
      );
      await tester.pumpAndSettle();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
      });
      return (
        source: source,
        store: store,
        backend: backend,
        container: ProviderScope.containerOf(
          tester.element(find.byType(HyeraApp)),
        ),
      );
    }

    testWidgets('dari Beranda: membuka Chat, teks di kotak tulis, tidak '
        'terkirim', (tester) async {
      final env = await open(tester);
      expect(find.byType(ChatScreen), findsNothing);
      env.source.emit(const SharePayload(text: 'Tolong rangkum ini'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(env.container.read(chatDraftProvider).text, 'Tolong rangkum ini');
      expect(env.backend.repo.storedMessageCount, 0);
      expect(env.container.read(shareIntakeProvider), isNull);
    });

    testWidgets('peluncuran dingin: isi awal sudah menunggu saat Chat dibuka', (
      tester,
    ) async {
      final env = await open(
        tester,
        initial: const [SharePayload(text: 'dari peluncuran')],
      );
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(env.container.read(chatDraftProvider).text, 'dari peluncuran');
    });

    testWidgets('draf sudah ada: Pertahankan draf (bawaan) tidak mengubah', (
      tester,
    ) async {
      final env = await open(tester);
      env.container.read(chatDraftProvider).text = 'Draf lama';
      env.source.emit(const SharePayload(text: 'Teks baru'));
      await tester.pumpAndSettle();
      expect(find.text(AttachCopy.shareDraftTitle), findsOneWidget);
      await tester.tap(find.text(AttachCopy.shareKeepDraft));
      await tester.pumpAndSettle();
      expect(env.container.read(chatDraftProvider).text, 'Draf lama');
    });

    testWidgets('draf sudah ada: Tambahkan di bawah draf', (tester) async {
      final env = await open(tester);
      env.container.read(chatDraftProvider).text = 'Draf lama';
      env.source.emit(const SharePayload(text: 'Teks baru'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AttachCopy.shareAppend));
      await tester.pumpAndSettle();
      expect(
        env.container.read(chatDraftProvider).text,
        'Draf lama\n\nTeks baru',
      );
      expect(env.backend.repo.storedMessageCount, 0);
    });

    testWidgets('berkas masuk baki lewat pemeriksaan yang sama', (
      tester,
    ) async {
      final env = await open(tester);
      env.source.emit(
        const SharePayload(
          files: [
            RawPick(
              path: '/c/hyera_share/1/f',
              name: 'Laporan.pdf',
              size: 2048,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Hapus Laporan.pdf'), findsOneWidget);
      expect(env.container.read(attachmentTrayProvider), hasLength(1));
      expect(env.backend.repo.storedMessageCount, 0);
      expect(env.backend.repo.storedUploadCount, 0); // belum ada unggahan
    });

    testWidgets('baki berisi + berkas jenis lain: sheet Pertahankan / Ganti', (
      tester,
    ) async {
      final env = await open(tester);
      env.source.emit(
        const SharePayload(
          files: [
            RawPick(path: '/c/hyera_share/1/f', name: 'a.pdf', size: 2048),
          ],
        ),
      );
      await tester.pumpAndSettle();
      env.source.emit(
        const SharePayload(
          files: [
            RawPick(path: '/c/hyera_share/2/f', name: 'f.jpg', size: 2048),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AttachCopy.mixedTitle), findsOneWidget);
      await tester.tap(find.text(AttachCopy.keep));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Hapus a.pdf'), findsOneWidget);
      expect(find.byTooltip('Hapus f.jpg'), findsNothing);
    });

    testWidgets('teks + berkas sekaligus: teks ke draf, berkas ke baki', (
      tester,
    ) async {
      final env = await open(tester);
      env.source.emit(
        const SharePayload(
          text: 'Catatan',
          files: [
            RawPick(path: '/c/hyera_share/1/f', name: 'a.pdf', size: 2048),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(env.container.read(chatDraftProvider).text, 'Catatan');
      expect(find.byTooltip('Hapus a.pdf'), findsOneWidget);
    });

    testWidgets('server belum menerima berkas: pesan jujur, teks tetap', (
      tester,
    ) async {
      final env = await open(tester, attachments: false);
      env.source.emit(
        const SharePayload(
          text: 'tautan',
          files: [
            RawPick(path: '/c/hyera_share/1/f', name: 'a.pdf', size: 2048),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AttachCopy.shareNoFiles), findsOneWidget);
      expect(env.container.read(chatDraftProvider).text, 'tautan');
      expect(env.container.read(attachmentTrayProvider), isEmpty);
    });

    testWidgets('belum pairing: layar Pairing menjelaskan, tidak ada Chat', (
      tester,
    ) async {
      final env = await open(tester, signIn: false);
      env.source.emit(const SharePayload(text: 'pribadi'));
      await tester.pumpAndSettle();
      expect(find.text(AttachCopy.sharePairFirst), findsOneWidget);
      expect(find.byType(ChatScreen), findsNothing);
      expect(env.container.read(chatDraftProvider).text, isEmpty);
    });
  });
}
