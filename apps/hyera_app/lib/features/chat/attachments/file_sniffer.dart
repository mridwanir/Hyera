import 'dart:typed_data';

import '../../../core/backend/models.dart';

/// Jenis berkas hasil endus isi. MIME dari sini yang dikirim ke gateway;
/// nama dan MIME dari pemilih atau pengirim tidak dipercaya.
class SniffedType {
  const SniffedType(this.kind, this.mime);

  final AttachmentKind kind;
  final String mime;
}

const xlsxMime =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
const xlsMime = 'application/vnd.ms-excel';
const csvMime = 'text/csv';

/// Jumlah byte awal yang dibaca untuk mengendus (gateway membaca 256).
const sniffHeadBytes = 4096;

const _heicBrands = {
  'heic',
  'heix',
  'hevc',
  'hevx',
  'heim',
  'heis',
  'mif1',
  'msf1',
};
const _m4aBrands = {
  'M4A ', 'M4B ', 'mp41', 'mp42', 'isom', 'iso2', 'iso4', 'iso5', 'iso6', //
  'dash', '3gp4', '3gp5',
};

/// Mengendus jenis dari [head] (byte awal berkas) dan [name] (hanya untuk
/// membedakan XLSX/CSV dari ZIP/teks biasa). `null` = jenis tidak didukung.
///
/// Meniru pengendus gateway (`uploads.sniff`); gateway tetap memeriksa ulang
/// isi lengkapnya, jadi XLSX bermakro atau ZIP lain tetap ditolak di server.
SniffedType? sniffFile(Uint8List head, String name) {
  bool starts(List<int> sig, [int at = 0]) {
    if (head.length < at + sig.length) return false;
    for (var i = 0; i < sig.length; i++) {
      if (head[at + i] != sig[i]) return false;
    }
    return true;
  }

  String ascii(int from, int to) =>
      head.length < to ? '' : String.fromCharCodes(head.sublist(from, to));
  final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';

  if (starts(const [0x25, 0x50, 0x44, 0x46, 0x2D])) {
    return const SniffedType(AttachmentKind.pdf, 'application/pdf');
  }
  if (starts(const [0xFF, 0xD8, 0xFF])) {
    return const SniffedType(AttachmentKind.image, 'image/jpeg');
  }
  if (starts(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return const SniffedType(AttachmentKind.image, 'image/png');
  }
  if (ascii(0, 4) == 'RIFF' && ascii(8, 12) == 'WEBP') {
    return const SniffedType(AttachmentKind.image, 'image/webp');
  }
  if (head.length >= 12 && ascii(4, 8) == 'ftyp') {
    final size = ByteData.sublistView(head).getUint32(0);
    final end = size < head.length ? size : head.length;
    final brands = <String>[
      ascii(8, 12),
      for (var i = 16; i + 4 <= end; i += 4) ascii(i, i + 4),
    ];
    if (brands.any((b) => b == 'avif' || b == 'avis')) return null;
    if (_heicBrands.contains(brands.first)) {
      return const SniffedType(AttachmentKind.image, 'image/heic');
    }
    if (brands.any(_m4aBrands.contains)) {
      return const SniffedType(AttachmentKind.audio, 'audio/mp4');
    }
    return null;
  }
  if (ascii(0, 4) == 'OggS') {
    return const SniffedType(AttachmentKind.audio, 'audio/ogg');
  }
  if (ascii(0, 3) == 'ID3' ||
      (head.length > 1 && head[0] == 0xFF && head[1] & 0xE6 == 0xE2)) {
    return const SniffedType(AttachmentKind.audio, 'audio/mpeg');
  }
  if (starts(const [0x1A, 0x45, 0xDF, 0xA3]) &&
      String.fromCharCodes(head.take(64)).contains('webm')) {
    return const SniffedType(AttachmentKind.audio, 'audio/webm');
  }
  if (starts(const [0x50, 0x4B, 0x03, 0x04])) {
    // ZIP: hanya XLSX yang didukung; sisanya (docx, zip) ditolak.
    return ext == 'xlsx'
        ? const SniffedType(AttachmentKind.spreadsheet, xlsxMime)
        : null;
  }
  if (starts(const [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1])) {
    return ext == 'xls'
        ? const SniffedType(AttachmentKind.spreadsheet, xlsMime)
        : null;
  }
  if (ext == 'csv' && head.isNotEmpty && !_hasBinary(head)) {
    return const SniffedType(AttachmentKind.spreadsheet, csvMime);
  }
  return null;
}

bool _hasBinary(Uint8List bytes) {
  for (final b in bytes) {
    if (b <= 0x08 ||
        b == 0x0B ||
        b == 0x0C ||
        (b >= 0x0E && b <= 0x1F) ||
        b == 0x7F) {
      return true;
    }
  }
  return false;
}
