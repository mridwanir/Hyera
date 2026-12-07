// app-v0.1.5 F-APP-20: tautan https di balasan HYERA bisa diketuk.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/theme/app_theme.dart';
import 'package:hyera_app/features/chat/presentation/chat_links.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';

List<String> _links(String text) => [
  for (final c in splitLinks(text))
    if (c.isLink) c.text,
];

Future<List<Uri>> _pump(
  WidgetTester tester,
  Widget child, {
  bool opens = true,
  Brightness brightness = Brightness.light,
}) async {
  final opened = <Uri>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        linkOpenerProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return opens;
        }),
      ],
      child: MaterialApp(
        theme: brightness == Brightness.light
            ? AppTheme.light()
            : AppTheme.dark(),
        home: Scaffold(body: SelectionArea(child: child)),
      ),
    ),
  );
  return opened;
}

TextSpan? _spanWith(WidgetTester tester, String text) {
  TextSpan? found;
  for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
    rich.text.visitChildren((span) {
      if (span is TextSpan && span.text == text) found = span;
      return found == null;
    });
  }
  return found;
}

void main() {
  group('splitLinks', () {
    test('mendeteksi https dan membuang tanda baca penutup', () {
      expect(
        _links(
          'Buka https://drive.google.com/file/d/abc/view. Atau '
          '(https://example.com/a_(b)) dan HTTPS://Example.com/x?y=1&z=2!',
        ),
        [
          'https://drive.google.com/file/d/abc/view',
          'https://example.com/a_(b)',
          'HTTPS://Example.com/x?y=1&z=2',
        ],
      );
    });

    test('teks di luar tautan tetap utuh', () {
      const text = 'Lihat https://example.com/a, lalu selesai.';
      expect(splitLinks(text).map((c) => c.text).join(), text);
    });

    test('skema selain https ditolak', () {
      expect(
        _links(
          'http://example.com intent://scan#Intent;end file:///sdcard/a.txt '
          'javascript:alert(1) tel:123 mailto:a@b.c ftp://x.y',
        ),
        isEmpty,
      );
    });

    test('https tanpa host atau dengan kredensial ditolak', () {
      expect(_links('https:// kosong https:///path'), isEmpty);
      expect(_links('https://user:pass@example.com/x'), isEmpty);
    });
  });

  group('LinkifiedText di AssistantMessage', () {
    testWidgets('tautan bergaris bawah, warna primary, berlabel semantik', (
      tester,
    ) async {
      await _pump(
        tester,
        const AssistantMessage(text: 'Dokumen: https://example.com/doc ok'),
      );
      final span = _spanWith(tester, 'https://example.com/doc')!;
      final scheme = Theme.of(
        tester.element(find.byType(AssistantMessage)),
      ).colorScheme;
      expect(span.style?.decoration, TextDecoration.underline);
      expect(span.style?.color, scheme.primary);
      expect(span.semanticsLabel, 'Tautan https://example.com/doc');
      expect(span.recognizer, isA<TapGestureRecognizer>());
    });

    testWidgets('tap tautan memanggil launcher dengan URI https', (
      tester,
    ) async {
      final opened = await _pump(
        tester,
        const AssistantMessage(text: 'Buka https://example.com/doc ya'),
      );
      await tester.tapOnText(
        find.textRange.ofSubstring('https://example.com/doc'),
      );
      await tester.pump();
      expect(opened, [Uri.parse('https://example.com/doc')]);
      expect(find.text(linkOpenFailedText), findsNothing);
    });

    testWidgets('gagal dibuka → snackbar singkat, tanpa crash', (tester) async {
      await _pump(
        tester,
        const AssistantMessage(text: 'Buka https://example.com/doc ya'),
        opens: false,
      );
      await tester.tapOnText(
        find.textRange.ofSubstring('https://example.com/doc'),
      );
      await tester.pump();
      expect(find.text(linkOpenFailedText), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('skema ditolak tidak bisa diketuk', (tester) async {
      await _pump(
        tester,
        const AssistantMessage(
          text: 'http://example.com javascript:alert(1) intent://x',
        ),
      );
      for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
        rich.text.visitChildren((span) {
          expect((span as TextSpan).recognizer, isNull);
          return true;
        });
      }
    });

    testWidgets('pesan owner tidak di-linkify', (tester) async {
      final opened = await _pump(
        tester,
        const UserBubble(text: 'https://example.com/doc'),
      );
      expect(find.byType(LinkifiedText), findsNothing);
      expect(_spanWith(tester, 'https://example.com/doc')?.recognizer, isNull);
      await tester.tap(find.text('https://example.com/doc'));
      await tester.pump();
      expect(opened, isEmpty);
    });

    for (final b in Brightness.values) {
      testWidgets('kontras teks tautan AA (${b.name})', (tester) async {
        await _pump(
          tester,
          const AssistantMessage(text: 'Lihat https://example.com/doc'),
          brightness: b,
        );
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      });
    }
  });
}
