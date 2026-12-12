/// Parser chip sumber D7 (`screen-specifications.md` §D7-B), port dari
/// `parseSources` prototipe v0.2. **Presentasi saja**: fungsi murni, tidak
/// memanggil apa pun dan tidak mengubah data. Prinsip: kalau ragu, tampilkan
/// teks asli apa adanya.
library;

import 'package:characters/characters.dart';

/// Jenis locator: `hlm. N` (halaman) atau `bagian N`.
enum SourceKind { page, section }

/// Satu sumber yang disebut di jawaban. [name] adalah nama ternormalisasi
/// **utuh** (belum disamarkan/dipotong).
class SourceRef {
  const SourceRef({
    required this.name,
    required this.kind,
    required this.from,
    required this.to,
  });

  final String name;
  final SourceKind kind;
  final int from;
  final int to;

  /// Locator tampil: `N` atau rentang `N–M` (en dash).
  String get loc => to > from ? '$from–$to' : '$from';

  /// Aturan 9: nama mirip id disamarkan; selain itu dipotong tengah.
  String get displayName =>
      _looksLikeId(name) ? sourceUnnamed : middleTruncate(name);

  /// Aturan 10: teks chip.
  String get chipText =>
      '$displayName · ${kind == SourceKind.page ? 'hlm.' : 'bagian'} $loc';

  /// Aturan 10: label pembaca layar, nama utuh (tetap disamarkan bila mirip
  /// id).
  String get semanticsLabel {
    final word = kind == SourceKind.page ? 'halaman' : 'bagian';
    final range = to > from ? '$from sampai $to' : '$from';
    return 'Sumber: ${_looksLikeId(name) ? sourceUnnamed : name}, $word $range';
  }
}

/// Hasil parser: badan teks yang tampil dan chip (urutan kemunculan pertama).
class ParsedAnswer {
  const ParsedAnswer(this.body, [this.sources = const []]);

  final String body;
  final List<SourceRef> sources;
}

const sourceUnnamed = 'Dokumen';

/// Panjang maksimum nama tampil, dalam grapheme.
const sourceNameMaxLength = 28;

final _citation = RegExp(
  r'\[([^\[\]\n]{1,120}?),[ \t]*(hlm\.?|hal\.?|halaman|p\.|bagian)[ \t]*'
  r'(\d{1,4})(?:[ \t]*[-–][ \t]*(\d{1,4}))?[ \t]*\]',
  caseSensitive: false,
);

/// Nama yang memuat locator sendiri = dua sitasi dalam satu kurung.
final _embedded = RegExp(
  r',\s*(?:hlm\.?|hal\.?|halaman|p\.|bagian)\s*\d',
  caseSensitive: false,
);

/// Daerah terlindungi: blok kode, code span, tautan Markdown, URL.
final _protected = RegExp(
  r'```[\s\S]*?(?:```|$)|`[^`\n]+`|\[[^\[\]\n]*\]\([^()\s]*\)'
  r'|https?:\/\/[^\s<>"]+',
  caseSensitive: false,
);

/// Pemisah kelompok sitasi berurutan (spasi/tab/NBSP + paling banyak satu
/// `,`/`;`).
final _groupSeparator = RegExp('^[ \t ]*[,;]?[ \t ]*\$');
final _labelColon = RegExp(':[ \t ]*\$');
final _whitespace = RegExp(r'\s+');
final _letterOrDigit = RegExp(r'[\p{L}\p{N}]', unicode: true);
final _idLike = RegExp(r'^[A-Za-z0-9_-]{20,}$');

const _stackable = '.,;:!?';
const _noSpaceBefore = '.,;:!?)]}';

bool _isHorizontalSpace(String c) => c == ' ' || c == '\t' || c == ' ';

bool _looksLikeId(String name) => _idLike.hasMatch(name);

/// Potong tengah di batas grapheme; ekstensi (≤ 5 karakter setelah titik
/// terakhir) tetap terlihat.
String middleTruncate(String name) {
  final g = name.characters.toList();
  if (g.length <= sourceNameMaxLength) return name;
  final dot = g.lastIndexOf('.');
  final ext = dot > 0 && g.length - dot <= 6 ? g.sublist(dot) : <String>[];
  final keep = sourceNameMaxLength - ext.length - 1;
  final base = g.sublist(0, g.length - ext.length);
  final head = (keep * 0.6).ceil();
  final tail = (keep * 0.4).floor();
  return '${base.take(head).join()}…'
      '${base.skip(base.length - tail).join()}${ext.join()}';
}

class _Candidate {
  const _Candidate(this.start, this.end, this.ref);

  final int start;
  final int end;
  final SourceRef ref;
}

class _Group {
  _Group(_Candidate first)
    : start = first.start,
      end = first.end,
      items = [first];

  final int start;
  int end;
  final List<_Candidate> items;
}

class _Cut {
  const _Cut(this.start, this.end, this.replacement, this.items);

  final int start;
  final int end;
  final String replacement;
  final List<_Candidate> items;
}

/// D7-A + D7-B. [sourceStatus] `error`/`empty_source` → parser tidak jalan;
/// `null` (termasuk item riwayat) → jalan.
ParsedAnswer parseSources(String text, [String? sourceStatus]) {
  final none = ParsedAnswer(text);
  if (sourceStatus == 'error' || sourceStatus == 'empty_source') return none;

  // Aturan 1–4: kandidat valid di luar daerah terlindungi.
  final protected = _protected.allMatches(text).toList();
  final candidates = <_Candidate>[];
  for (final m in _citation.allMatches(text)) {
    final a = m.start;
    final b = m.end;
    if (protected.any((p) => a < p.end && b > p.start)) continue;
    // Kurung bersarang/ter-escape.
    if (a > 0 && text[a - 1] == '[' || b < text.length && text[b] == ']') {
      continue;
    }
    final name = m[1]!.trim().replaceAll(_whitespace, ' ');
    if (name.isEmpty || name.contains('://') || _embedded.hasMatch(m[1]!)) {
      continue;
    }
    final kind = m[2]!.toLowerCase() == 'bagian'
        ? SourceKind.section
        : SourceKind.page;
    final from = int.parse(m[3]!);
    final to = m[4] == null ? from : int.parse(m[4]!);
    if (from < 1 || to < from) continue;
    candidates.add(
      _Candidate(a, b, SourceRef(name: name, kind: kind, from: from, to: to)),
    );
  }
  if (candidates.isEmpty) return none;

  // 7a: kelompok sitasi berurutan.
  final groups = <_Group>[];
  for (final c in candidates) {
    final last = groups.isEmpty ? null : groups.last;
    if (last != null &&
        _groupSeparator.hasMatch(text.substring(last.end, c.start))) {
      last.items.add(c);
      last.end = c.end;
    } else {
      groups.add(_Group(c));
    }
  }

  // 7b–7d: label yatim, spasi lokal, pagar tanda baca.
  final cuts = <_Cut>[];
  for (final g in groups) {
    final lineStart = g.start == 0
        ? 0
        : text.lastIndexOf('\n', g.start - 1) + 1;
    var lineEnd = text.indexOf('\n', g.end);
    if (lineEnd < 0) lineEnd = text.length;
    final before = text.substring(lineStart, g.start);
    var after = text.substring(g.end, lineEnd);
    if (after.endsWith('\r')) after = after.substring(0, after.length - 1);
    // Baris berakhir ":" → sitasi tetap di teks.
    if (_labelColon.hasMatch(before) && after.trim().isEmpty) continue;

    var start = g.start;
    var end = g.end;
    while (end < lineEnd && _isHorizontalSpace(text[end])) {
      end++;
    }
    final rest = text.substring(end, lineEnd);
    final atLineEnd = rest.isEmpty || rest[0] == '\r';
    var replacement = '';
    if (before.trim().isNotEmpty) {
      while (start > lineStart && _isHorizontalSpace(text[start - 1])) {
        start--;
      }
      if (!atLineEnd &&
          _stackable.contains(text[start - 1]) &&
          _stackable.contains(rest[0])) {
        return none;
      }
      replacement = atLineEnd || _noSpaceBefore.contains(rest[0]) ? '' : ' ';
    }
    cuts.add(_Cut(start, end, replacement, g.items));
  }
  if (cuts.isEmpty) return none;

  // Susun ulang; hanya batas pencabutan yang berubah.
  final buffer = StringBuffer();
  final marks = <int>[];
  var position = 0;
  for (final c in cuts) {
    buffer.write(text.substring(position, c.start));
    marks.add(buffer.length);
    buffer.write(c.replacement);
    position = c.end;
  }
  buffer.write(text.substring(position));
  var out = buffer.toString();

  // 7e: baris yang menjadi kosong karena pencabutan ikut dibuang.
  final lineStarts = {
    for (final p in marks) p == 0 ? 0 : out.lastIndexOf('\n', p - 1) + 1,
  }.toList()..sort((a, b) => b.compareTo(a));
  for (final start in lineStarts) {
    var end = out.indexOf('\n', start);
    if (end < 0) end = out.length;
    if (out.substring(start, end).trim().isNotEmpty) continue;
    if (end < out.length) {
      out = out.substring(0, start) + out.substring(end + 1);
    } else {
      var k = start;
      if (k > 0) {
        k--;
        if (k > 0 && out[k - 1] == '\r') k--;
      }
      out = out.substring(0, k);
    }
  }
  // Aturan 8: tanpa huruf/angka tersisa → teks asli.
  if (!_letterOrDigit.hasMatch(out)) return none;

  // Aturan 6: dedup nama asli + jenis + nilai.
  final seen = <(String, SourceKind, String)>{};
  final sources = [
    for (final c in cuts)
      for (final item in c.items)
        if (seen.add((item.ref.name, item.ref.kind, item.ref.loc))) item.ref,
  ];
  return ParsedAnswer(out, sources);
}
