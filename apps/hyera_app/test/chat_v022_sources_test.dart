// app-v0.2.2: D7 SourceChipRow (VQA-42–57) dan cuplikan balasan. Data
// sintetis saja.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';
import 'package:hyera_app/features/chat/presentation/message_actions.dart';
import 'package:hyera_app/features/chat/presentation/reply_widgets.dart';
import 'package:hyera_app/features/chat/presentation/source_chip_row.dart';

import 'helpers/navigation.dart';
import 'helpers/seeded_chat.dart';

const _five =
    'Ringkasan: A [Panduan Contoh.pdf, hlm. 1], B [Catatan Rapat Contoh.md, '
    'bagian 1], C [Brain Dump, bagian 2], D [Jadwal Kelas Contoh.pdf, hlm. 3], '
    'E [Memo Contoh.txt, bagian 1].';
const _one = 'Iuran bulanan Rp50.000 [Panduan Contoh.pdf, hlm. 3].';
const _long =
    'Target 120 kegiatan [Laporan Kegiatan Tahunan Yayasan Contoh 2026.pdf, '
    'hlm. 1234-1240].';

const _fourth = 'Sumber: Jadwal Kelas Contoh.pdf, halaman 3';

Finder _chip(String text) =>
    find.descendant(of: find.byType(SourceChipRow), matching: find.text(text));

Future<void> _screen(WidgetTester tester, double width, double scale) async {
  tester.view.physicalSize = Size(width * 2, 1600);
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

/// Label node pembaca layar menurut urutan penelusuran.
List<String> _traversal(WidgetTester tester) => [
  for (final node in tester.semantics.simulatedAccessibilityTraversal())
    node.label,
];

void main() {
  testWidgets('chip di bawah jawaban; badan tanpa sitasi', (tester) async {
    await openSeededChat(tester, [answered(1, _one)]);
    expect(find.text('Iuran bulanan Rp50.000.'), findsOneWidget);
    expect(find.text(SourceCopy.sources), findsOneWidget);
    expect(_chip('Panduan Contoh.pdf · hlm. 3'), findsOneWidget);
    expect(find.text(SourceCopy.partial), findsNothing);
  });

  testWidgets('tanpa sitasi: tanpa baris Sumber', (tester) async {
    await openSeededChat(tester, [answered(1, 'Sama-sama!')]);
    expect(find.text(SourceCopy.sources), findsNothing);
  });

  testWidgets('empty_source: teks apa adanya, tanpa chip', (tester) async {
    await openSeededChat(tester, [
      answered(1, _one, sourceStatus: 'empty_source'),
    ]);
    expect(find.text(_one), findsOneWidget);
    expect(find.text(SourceCopy.sources), findsNothing);
  });

  testWidgets('partial dengan chip: catatan di bawah chip', (tester) async {
    await openSeededChat(tester, [answered(1, _one, partial: true)]);
    final note = find.text(SourceCopy.partial);
    expect(note, findsOneWidget);
    expect(
      tester.getTopLeft(note).dy,
      greaterThan(
        tester.getBottomLeft(_chip('Panduan Contoh.pdf · hlm. 3')).dy,
      ),
    );
    expect(find.text('Sebagian (partial)'), findsNothing);
  });

  testWidgets('partial tanpa chip (T8): catatan tanpa label Sumber', (
    tester,
  ) async {
    await openSeededChat(tester, [
      answered(1, '[Panduan Contoh.pdf, hlm. 2]', sourceStatus: 'partial'),
    ]);
    expect(find.text(SourceCopy.partial), findsOneWidget);
    expect(find.text(SourceCopy.sources), findsNothing);
  });

  testWidgets('+N lainnya: diperluas per pesan dan bertahan ganti tab', (
    tester,
  ) async {
    await openSeededChat(tester, [answered(1, _five), answered(2, _five)]);
    expect(find.text(SourceCopy.more(2)), findsNWidgets(2));
    expect(_chip('Memo Contoh.txt · bagian 1'), findsNothing);
    await tester.ensureVisible(find.text(SourceCopy.more(2)).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(SourceCopy.more(2)).last);
    await tester.pumpAndSettle();
    expect(_chip('Memo Contoh.txt · bagian 1'), findsOneWidget);
    expect(find.text(SourceCopy.more(2)), findsOneWidget);
    await goTo(tester, NavTarget.home);
    await goTo(tester, NavTarget.chat);
    expect(_chip('Memo Contoh.txt · bagian 1'), findsOneWidget);
    expect(find.text(SourceCopy.more(2)), findsOneWidget);
  });

  testWidgets('Salin teks = teks asli termasuk sitasi (VQA-47)', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await openSeededChat(tester, [answered(1, _five)]);
    await tester.longPress(find.byType(AssistantMessage));
    await tester.pumpAndSettle();
    await tester.tap(find.text(MessageActionCopy.copy));
    await tester.pumpAndSettle();
    expect(copied, [_five]);
  });

  testWidgets('semantics: satu node per chip, urutan baca (VQA-49/55)', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await openSeededChat(tester, [answered(1, _five, partial: true)]);
    final labels = _traversal(tester);
    int at(String part) => labels.indexWhere((l) => l.contains(part));
    final order = [
      at('Ringkasan: A, B, C, D, E.'),
      labels.indexOf(SourceCopy.sources),
      labels.indexOf('Sumber: Panduan Contoh.pdf, halaman 1'),
      labels.indexOf('Sumber: Catatan Rapat Contoh.md, bagian 1'),
      labels.indexOf('Sumber: Brain Dump, bagian 2'),
      labels.indexOf(SourceCopy.moreSemantics(2)),
      labels.indexOf(SourceCopy.partial),
    ];
    expect(order, everyElement(greaterThanOrEqualTo(0)));
    expect(order, [...order]..sort());
    // Teks chip tidak dibaca terpisah.
    expect(labels.where((l) => l.contains('Brain Dump ·')), isEmpty);
    final chip = tester.getSemantics(
      find.bySemanticsLabel('Sumber: Brain Dump, bagian 2'),
    );
    expect(chip.flagsCollection.isButton, isFalse);
    expect(chip.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    handle.dispose();
  });

  testWidgets('fokus pembaca layar pindah ke chip ke-4 setelah +N', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final focused = <int>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
      SystemChannels.accessibility,
      (message) async {
        final map = message! as Map;
        if (map['type'] == 'focus') focused.add(map['nodeId'] as int);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        null,
      ),
    );
    await openSeededChat(tester, [answered(1, _five)]);
    await tester.tap(find.text(SourceCopy.more(2)));
    await tester.pumpAndSettle();
    final fourth = tester.getSemantics(find.bySemanticsLabel(_fourth));
    expect(focused, [fourth.id]);
    expect(find.bySemanticsLabel(SourceCopy.moreSemantics(2)), findsNothing);
    handle.dispose();
  });

  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('lebar $width dp, teks 2,0: tanpa overflow (VQA-48/56)', (
      tester,
    ) async {
      await _screen(tester, width, 2);
      await openSeededChat(tester, [
        answered(1, _five, partial: true),
        answered(2, _long),
      ]);
      expect(tester.takeException(), isNull);
      final column = tester.getRect(find.byType(AssistantMessage).last);
      final chip = tester.getRect(
        _chip('Laporan Kegiat…ntoh 2026.pdf · hlm. 1234–1240'),
      );
      expect(chip.right, lessThanOrEqualTo(column.right));
      final more = find.ancestor(
        of: find.text(SourceCopy.more(2)),
        matching: find.byType(InkWell),
      );
      await tester.scrollUntilVisible(
        more,
        -100,
        scrollable: find.byType(Scrollable).first,
      );
      final size = tester.getSize(more);
      expect(size.height, greaterThanOrEqualTo(48));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    });
  }

  group('cuplikan balasan', () {
    test('sitasi yang dilindungi atau label yatim tetap tampil', () {
      expect(
        replyExcerpt('Format: `[A.pdf, hlm. 2]`. Isi [B.pdf, hlm. 3].'),
        'Format: `[A.pdf, hlm. 2]`. Isi.',
      );
      expect(
        replyExcerpt('Sumber: [A.pdf, hlm. 2]'),
        'Sumber: [A.pdf, hlm. 2]',
      );
    });

    test('status error: sitasi tidak dicabut', () {
      expect(replyExcerpt(_one, 'error'), _one);
    });

    test('potongan 200 karakter tidak membelah emoji', () {
      const family = '👨‍👩‍👧';
      final out = replyExcerpt(family * 60);
      expect(out.length, lessThanOrEqualTo(replyExcerptMaxLength));
      expect(out, '${family * (199 ~/ family.length)}…');
    });
  });
}
