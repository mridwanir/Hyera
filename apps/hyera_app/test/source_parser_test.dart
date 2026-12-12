// Parser chip sumber D7 (app-v0.2.2). Fixture `fixtures/d7e_cases.json`
// diturunkan dari tabel D7-E (data sintetis).
import 'dart:convert';
import 'dart:io';

import 'package:characters/characters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/features/chat/domain/source_parser.dart';

void main() {
  final cases =
      (jsonDecode(File('test/fixtures/d7e_cases.json').readAsStringSync())
              as List)
          .cast<Map<String, dynamic>>();

  test('fixture memuat 51 kasus', () {
    expect(cases, hasLength(51));
    expect({for (final c in cases) c['id']}, hasLength(51));
  });

  group('D7-E', () {
    for (final c in cases) {
      test('${c['id']} ${c['kasus']}', () {
        final chips = (c['chips'] as List).cast<Map<String, dynamic>>();
        for (final status in (c['statuses'] as List).cast<String?>()) {
          final out = parseSources(c['input'] as String, status);
          expect(out.body, c['body'], reason: 'badan ($status)');
          expect(
            [for (final s in out.sources) s.chipText],
            [for (final s in chips) s['text']],
            reason: 'chip ($status)',
          );
          expect(
            [for (final s in out.sources) s.name],
            [for (final s in chips) s['name']],
          );
          expect(
            [for (final s in out.sources) s.semanticsLabel],
            [for (final s in chips) s['semantics']],
          );
        }
      });
    }
  });

  group('tambahan', () {
    const cited = 'Iuran Rp50.000 [Panduan Contoh.pdf, hlm. 3].';

    test('D7-A: status error/empty_source → teks asli tanpa chip', () {
      for (final status in ['error', 'empty_source']) {
        final out = parseSources(cited, status);
        expect(out.body, cited);
        expect(out.sources, isEmpty);
      }
      // Riwayat tidak membawa status: parser jalan.
      expect(parseSources(cited).sources, hasLength(1));
    });

    test('potong tengah di batas grapheme', () {
      const flag = '🇮🇩';
      final name = '${flag * 40}.pdf';
      final out = middleTruncate(name);
      expect(out.characters.length, sourceNameMaxLength);
      expect(out.endsWith('.pdf'), isTrue);
      expect(
        out.characters.every(
          (g) => [flag, '…', '.', 'p', 'd', 'f'].contains(g),
        ),
        isTrue,
      );
    });

    test('sitasi di awal teks dan teks kosong tidak melempar error', () {
      expect(parseSources('').body, '');
      expect(parseSources('[A.pdf, hlm. 1] berlaku.').body, 'berlaku.');
      expect(parseSources('[A.pdf, hlm. 1]\nIsi.').body, 'Isi.');
      expect(parseSources('Isi.\n[A.pdf, hlm. 1]').body, 'Isi.');
      expect(parseSources('Isi.\r\n[A.pdf, hlm. 1]').body, 'Isi.');
    });
  });
}
