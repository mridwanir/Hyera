// app-v0.3.1 L2/L6: pengendus jenis, aturan satu pesan, penyimpanan lokal dan
// baki lampiran. Berkas sintetis di folder sementara; tanpa jaringan.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/features/chat/attachments/attachment_models.dart';
import 'package:hyera_app/features/chat/attachments/attachment_picker.dart';
import 'package:hyera_app/features/chat/attachments/attachment_rules.dart';
import 'package:hyera_app/features/chat/attachments/attachment_store.dart';
import 'package:hyera_app/features/chat/attachments/attachment_tray.dart';
import 'package:hyera_app/features/chat/attachments/file_sniffer.dart';

Uint8List _b(List<int> head, [int pad = 32]) =>
    Uint8List.fromList([...head, ...List.filled(pad, 0x61)]);

Uint8List _ascii(String s) => Uint8List.fromList(s.codeUnits);

final _pdf = _ascii('%PDF-1.7\n%sintetis');
final _jpg = _b([0xFF, 0xD8, 0xFF, 0xE0]);
final _png = _b([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
Uint8List _ftyp(String brand) {
  final data = ByteData(24)..setUint32(0, 24);
  final bytes = data.buffer.asUint8List();
  bytes.setRange(4, 8, 'ftyp'.codeUnits);
  bytes.setRange(8, 12, brand.codeUnits);
  bytes.setRange(16, 20, brand.codeUnits);
  return bytes;
}

PickedAttachment _item(
  String id,
  AttachmentKind kind, {
  String path = '/tmp/x',
}) => PickedAttachment(
  id: id,
  name: '$id.bin',
  mime: 'x/y',
  size: 10,
  kind: kind,
  path: path,
);

void main() {
  group('pengendus jenis (isi, bukan nama atau MIME pengirim)', () {
    test('jenis yang didukung dikenali dari isinya', () {
      expect(sniffFile(_pdf, 'a.dat')!.mime, 'application/pdf');
      expect(sniffFile(_jpg, 'a.dat')!.mime, 'image/jpeg');
      expect(sniffFile(_png, 'a.dat')!.mime, 'image/png');
      expect(
        sniffFile(
          _b([...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WEBP'.codeUnits]),
          'a',
        )!.mime,
        'image/webp',
      );
      expect(sniffFile(_ftyp('heic'), 'IMG.HEIC')!.mime, 'image/heic');
      expect(sniffFile(_ftyp('M4A '), 'rekaman.m4a')!.mime, 'audio/mp4');
      expect(sniffFile(_ascii('OggS....'), 'a.ogg')!.mime, 'audio/ogg');
      expect(sniffFile(_ascii('ID3\x03....'), 'a.mp3')!.mime, 'audio/mpeg');
      expect(
        sniffFile(_b([0x1A, 0x45, 0xDF, 0xA3, ...'webm'.codeUnits]), 'a')!.mime,
        'audio/webm',
      );
    });

    test('ekstensi pdf tetapi isi PNG → dikenali sebagai gambar', () {
      final t = sniffFile(_png, 'tagihan.pdf')!;
      expect(t.kind, AttachmentKind.image);
      expect(t.mime, 'image/png');
    });

    test('isi bukan PDF walau bernama .pdf → ditolak', () {
      expect(sniffFile(_ascii('MZ\x90\x00 program'), 'tagihan.pdf'), isNull);
    });

    test('ZIP hanya diterima sebagai .xlsx; docx dan zip ditolak', () {
      final zip = _b([0x50, 0x4B, 0x03, 0x04]);
      expect(sniffFile(zip, 'a.xlsx')!.kind, AttachmentKind.spreadsheet);
      expect(sniffFile(zip, 'a.docx'), isNull);
      expect(sniffFile(zip, 'arsip.zip'), isNull);
    });

    test('XLS (OLE2) hanya sebagai .xls', () {
      final ole = _b([0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1]);
      expect(sniffFile(ole, 'a.xls')!.mime, xlsMime);
      expect(sniffFile(ole, 'a.doc'), isNull);
    });

    test('CSV: teks tanpa byte biner dan berekstensi .csv', () {
      expect(sniffFile(_ascii('a,b\n1,2\n'), 'data.csv')!.mime, csvMime);
      expect(sniffFile(_ascii('a,b\n1,2\n'), 'data.txt'), isNull);
      expect(sniffFile(_b([0x61, 0x00, 0x62]), 'data.csv'), isNull);
      expect(sniffFile(Uint8List(0), 'kosong.csv'), isNull);
    });

    test('AVIF dan video ftyp lain ditolak', () {
      expect(sniffFile(_ftyp('avif'), 'a.avif'), isNull);
      expect(sniffFile(_ftyp('qt  '), 'a.mov'), isNull);
    });
  });

  group('aturan satu pesan (§4.2) dengan angka dari me.limits', () {
    const rules = AttachmentRules(UploadLimits.fallback);
    final img = [
      for (var i = 0; i < 7; i++) _item('i$i', AttachmentKind.image),
    ];

    test('baki kosong: 1 dokumen / 1 audio / foto muat diterima', () {
      expect(
        rules.plan(const [], [_item('d', AttachmentKind.pdf)]),
        isA<AddAll>(),
      );
      expect(
        rules.plan(const [], [_item('a', AttachmentKind.audio)]),
        isA<AddAll>(),
      );
      expect(rules.plan(const [], img.take(5).toList()), isA<AddAll>());
    });

    test('6–7 foto: tidak dibuang diam-diam, ditawari "Ambil 5 pertama"', () {
      final plan = rules.plan(const [], img) as AddTooManyImages;
      expect(plan.take, 5);
      expect(plan.chosen, 7);
      expect(plan.max, 5);
    });

    test('foto bertambah ke baki: sisa tempat dihitung', () {
      final plan =
          rules.plan(img.take(3).toList(), img.skip(3).take(4).toList())
              as AddTooManyImages;
      expect(plan.take, 2);
      expect(
        rules.plan(img.take(3).toList(), img.skip(3).take(2).toList()),
        isA<AddAll>(),
      );
    });

    test('jenis campur: sheet Pertahankan / Ganti', () {
      expect(
        rules.plan(
          [_item('d', AttachmentKind.pdf)],
          [_item('i', AttachmentKind.image)],
        ),
        isA<AddMixed>(),
      );
      expect(
        rules.plan(img.take(2).toList(), [_item('d', AttachmentKind.pdf)]),
        isA<AddMixed>(),
      );
    });

    test('penuh: jenis sama ditolak, jenis lain tetap ditawari ganti', () {
      expect(rules.isFull([_item('d', AttachmentKind.pdf)]), isTrue);
      expect(rules.isFull(img.take(4).toList()), isFalse);
      expect(rules.isFull(img.take(5).toList()), isTrue);
      expect(
        rules.plan(
          [_item('d', AttachmentKind.pdf)],
          [_item('e', AttachmentKind.spreadsheet)],
        ),
        isA<AddFull>(),
      );
      expect(
        rules.plan(
          [_item('d', AttachmentKind.pdf)],
          [_item('i', AttachmentKind.image)],
        ),
        isA<AddMixed>(),
      );
    });

    test('batas foto mengikuti me.limits, bukan konstanta', () {
      const three = AttachmentRules(
        UploadLimits(maxUploadBytes: 1000, maxImagesPerMessage: 3),
      );
      expect(
        three.plan(const [], img.take(4).toList()),
        isA<AddTooManyImages>(),
      );
      expect(three.isFull(img.take(3).toList()), isTrue);
    });
  });

  group('AttachmentStore: cek ukuran dan jenis sebelum menyimpan (L6)', () {
    late Directory tmp;
    late Directory cache; // tempat plugin menaruh berkas
    late AttachmentStore store;
    const limits = UploadLimits(maxUploadBytes: 1000, maxImagesPerMessage: 5);

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('hyera_att_test');
      cache = Directory('${tmp.path}/plugin')..createSync();
      store = AttachmentStore(root: Directory('${tmp.path}/hyera_attachments'));
      addTearDown(() => tmp.deleteSync(recursive: true));
    });

    RawPick write(String name, List<int> bytes) {
      final f = File('${cache.path}/$name')..writeAsBytesSync(bytes);
      return RawPick(path: f.path, name: name, size: bytes.length);
    }

    test('berkas lolos dipindahkan ke folder milik store', () async {
      final v = await store.vet([write('Laporan.pdf', _pdf)], limits);
      expect(v.rejected, isEmpty);
      final a = v.accepted.single;
      expect(a.kind, AttachmentKind.pdf);
      expect(a.mime, 'application/pdf');
      expect(a.size, _pdf.length);
      expect(a.path, startsWith(store.root.path));
      expect(File(a.path).existsSync(), isTrue);
      expect(cache.listSync(), isEmpty); // dipindahkan, bukan digandakan
      expect(await store.fileCount(), 1);
    });

    test(
      'terlalu besar: ditolak sebelum disimpan dan dibuang dari cache',
      () async {
        final v = await store.vet([
          write('besar.pdf', [..._pdf, ...List.filled(2000, 1)]),
        ], limits);
        expect(v.accepted, isEmpty);
        expect(v.rejected.single.reason, RejectReason.tooLarge);
        expect(cache.listSync(), isEmpty);
        expect(await store.fileCount(), 0);
        expect(
          rejectionMessage(v.rejected.single, limits),
          'besar.pdf lebih dari 0 MB.', // 1000 B → 0 MB; angka dari limits
        );
      },
    );

    test('pesan terlalu besar memakai MB dari me.limits', () {
      expect(
        rejectionMessage(
          const RejectedPick('x.pdf', RejectReason.tooLarge),
          UploadLimits.fallback,
        ),
        'x.pdf lebih dari 20 MB.',
      );
    });

    test('jenis tak didukung ditolak dan dibuang', () async {
      final v = await store.vet([
        write('catatan.docx', _b([0x50, 0x4B, 0x03, 0x04])),
      ], limits);
      expect(v.rejected.single.reason, RejectReason.unsupported);
      expect(
        rejectionMessage(v.rejected.single, limits),
        'HYERA App belum bisa mengirim jenis berkas ini.',
      );
      expect(cache.listSync(), isEmpty);
      expect(await store.fileCount(), 0);
    });

    test(
      'berkas kosong ditolak; jalur dan karakter kontrol dibersihkan',
      () async {
        final empty = await store.vet([write('kosong.csv', [])], limits);
        expect(empty.rejected.single.reason, RejectReason.unsupported);
        final v = await store.vet([
          RawPick(
            path: write('tmp1', _jpg).path,
            name: '../../etc/pas\x00swd.jpg',
            size: _jpg.length,
          ),
        ], limits);
        final a = v.accepted.single;
        expect(a.name, isNot(contains('/')));
        expect(a.name, isNot(contains('\x00')));
        expect(a.path, startsWith(store.root.path));
      },
    );

    test(
      'delete menghapus berkas dan folder kosongnya; sweepAll membersihkan',
      () async {
        final v = await store.vet([
          write('a.pdf', _pdf),
          write('b.pdf', _pdf),
        ], limits);
        await store.delete(v.accepted.first.path);
        expect(await store.fileCount(), 1);
        expect(
          Directory(File(v.accepted.first.path).parent.path).existsSync(),
          isFalse,
        );
        await store.sweepAll(); // App dimulai ulang
        expect(await store.fileCount(), 0);
        expect(store.root.existsSync(), isFalse);
      },
    );
  });

  group('baki lampiran (AttachmentTrayController)', () {
    late Directory tmp;
    late Directory cache;
    late ProviderContainer c;
    late AttachmentStore store;
    late _FakePicker picker;
    const limits = UploadLimits(maxUploadBytes: 5000, maxImagesPerMessage: 5);

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('hyera_tray_test');
      cache = Directory('${tmp.path}/plugin')..createSync();
      store = AttachmentStore(root: Directory('${tmp.path}/hyera_attachments'));
      picker = _FakePicker();
      c = ProviderContainer(
        overrides: [
          attachmentStoreProvider.overrideWithValue(store),
          attachmentPickerProvider.overrideWithValue(picker),
          uploadLimitsProvider.overrideWithValue(limits),
        ],
      );
      addTearDown(() {
        c.dispose();
        tmp.deleteSync(recursive: true);
      });
    });

    RawPick raw(String name, List<int> bytes) {
      final f = File('${cache.path}/$name')..writeAsBytesSync(bytes);
      return RawPick(path: f.path, name: name, size: bytes.length);
    }

    AttachmentTrayController tray() => c.read(attachmentTrayProvider.notifier);
    List<PickedAttachment> items() => c.read(attachmentTrayProvider);

    test('batal memilih (kosong/null): tidak ada perubahan', () async {
      expect((await tray().takePhoto()).added, 0);
      expect((await tray().pickPhotos()).added, 0);
      expect((await tray().pickFile()).added, 0);
      expect(items(), isEmpty);
    });

    test(
      'izin kamera ditolak → hasil permissionDenied, teks tidak berubah',
      () async {
        picker.deny = true;
        final r = await tray().takePhoto();
        expect(r.permissionDenied, isTrue);
        expect(items(), isEmpty);
      },
    );

    test('galeri 3 foto masuk baki', () async {
      picker.photos = [for (var i = 0; i < 3; i++) raw('f$i.jpg', _jpg)];
      final r = await tray().pickPhotos();
      expect(r.added, 3);
      expect(items(), hasLength(3));
    });

    test('7 foto: belum masuk; "Ambil 5 pertama" membuang sisanya', () async {
      final r = await tray().addRaw([
        for (var i = 0; i < 7; i++) raw('f$i.jpg', _jpg),
      ]);
      expect(items(), isEmpty);
      final plan = r.pending!.plan as AddTooManyImages;
      expect(plan.chosen, 7);
      await tray().takeFirst(r.pending!);
      expect(items(), hasLength(5));
      expect(await store.fileCount(), 5); // 2 sisanya dihapus
      expect(tray().isFull, isTrue);
    });

    test('7 foto lalu Batal: semuanya dibuang', () async {
      final r = await tray().addRaw([
        for (var i = 0; i < 7; i++) raw('f$i.jpg', _jpg),
      ]);
      await tray().discard(r.pending!);
      expect(items(), isEmpty);
      expect(await store.fileCount(), 0);
    });

    test(
      'campuran: Pertahankan membuang yang baru; Ganti membuang yang lama',
      () async {
        await tray().addRaw([raw('a.pdf', _pdf)]);
        final keepMixed = await tray().addRaw([raw('f.jpg', _jpg)]);
        expect(keepMixed.pending!.plan, isA<AddMixed>());
        await tray().discard(keepMixed.pending!);
        expect(items().single.kind, AttachmentKind.pdf);
        expect(await store.fileCount(), 1);

        final replace = await tray().addRaw([
          raw('f1.jpg', _jpg),
          raw('f2.jpg', _jpg),
        ]);
        await tray().replaceWith(replace.pending!);
        expect(items().map((i) => i.kind), everyElement(AttachmentKind.image));
        expect(items(), hasLength(2));
        expect(await store.fileCount(), 2); // PDF lama sudah terhapus
      },
    );

    test('baki penuh (1 dokumen): pilihan sejenis ditolak "penuh"', () async {
      await tray().addRaw([raw('a.pdf', _pdf)]);
      final r = await tray().addRaw([raw('b.pdf', _pdf)]);
      expect(r.full, isTrue);
      expect(items(), hasLength(1));
      expect(await store.fileCount(), 1); // berkas kedua tidak tertinggal
    });

    test('ditolak per berkas: pesan jujur, yang lolos tetap masuk', () async {
      final r = await tray().addRaw([
        raw('ok.pdf', _pdf),
        raw('besar.jpg', [..._jpg, ...List.filled(6000, 1)]),
        raw('x.docx', _b([0x50, 0x4B, 0x03, 0x04])),
      ]);
      expect(r.messages, hasLength(2));
      expect(r.messages[0], contains('lebih dari'));
      expect(r.messages[1], contains('belum bisa mengirim'));
      // 1 PDF + (PDF tunggal) masuk; sisanya tidak.
      expect(items().single.name, 'ok.pdf');
      expect(await store.fileCount(), 1);
    });

    test('✕ menghapus satu item beserta salinan lokalnya', () async {
      await tray().addRaw([raw('f1.jpg', _jpg), raw('f2.jpg', _jpg)]);
      await tray().remove(items().first.id);
      expect(items(), hasLength(1));
      expect(await store.fileCount(), 1);
      await tray().clear();
      expect(items(), isEmpty);
      expect(await store.fileCount(), 0);
    });

    test(
      'takeForSend: baki kosong tetapi berkas dipertahankan untuk pesan',
      () async {
        await tray().addRaw([raw('a.pdf', _pdf)]);
        final owned = tray().takeForSend();
        expect(items(), isEmpty);
        expect(owned, hasLength(1));
        expect(File(owned.single.path).existsSync(), isTrue);
      },
    );
  });
}

class _FakePicker implements AttachmentPicker {
  bool deny = false;
  RawPick? photo;
  List<RawPick> photos = [];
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
