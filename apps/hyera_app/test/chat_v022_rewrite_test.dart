// app-v0.2.2: VD-B22 "Tulis ulang" saat kotak tulis berisi draf (VQA-58/59).
// Data sintetis saja.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/features/chat/domain/chat_entry.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';
import 'package:hyera_app/features/chat/presentation/chat_screen.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';
import 'package:hyera_app/features/chat/presentation/rewrite_sheet.dart';

import 'helpers/seeded_chat.dart';

const _failedText = 'Catat makan siang 25000';
const _draft = 'Draf lain yang belum dikirim';

const _failed = ChatEntry(
  clientMessageId: 'msg-seed-fail',
  text: _failedText,
  status: ChatEntryStatus.error,
  messageId: 'user-seed-fail',
  jobId: 'job-seed-fail',
  errorMessage: 'HYERA sedang tidak bisa memproses permintaan.',
  processFailed: true,
);

Finder get _rewrite => find.widgetWithText(TextButton, ChatCopy.rewrite);
Finder get _sheet => find.text(RewriteCopy.title);

TextEditingController _input(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!;

int _entries(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(ChatScreen)),
).read(chatControllerProvider).length;

Future<void> _open(WidgetTester tester, {String draft = _draft}) async {
  await openSeededChat(tester, const [_failed]);
  await tester.enterText(find.byType(TextField), draft);
  await tester.pump();
  await tester.tap(_rewrite);
  await tester.pumpAndSettle();
}

bool _rewriteHasFocus(WidgetTester tester) =>
    tester.widget<TextButton>(_rewrite).focusNode!.hasFocus;

void main() {
  for (final (name, draft) in [
    ('kosong', ''),
    ('hanya spasi', '   '),
    ('sama dengan pesan gagal', ' $_failedText '),
  ]) {
    testWidgets('kotak $name: tanpa sheet, langsung diisi', (tester) async {
      await _open(tester, draft: draft);
      expect(_sheet, findsNothing);
      expect(_input(tester).text, _failedText);
      expect(find.text(ChatCopy.rewriteHint), findsOneWidget);
      expect(_entries(tester), 1);
    });
  }

  testWidgets('draf lain: sheet tampil, draf belum berubah', (tester) async {
    await _open(tester);
    expect(_sheet, findsOneWidget);
    expect(find.text(RewriteCopy.body), findsOneWidget);
    expect(find.text(RewriteCopy.current), findsOneWidget);
    expect(find.text(RewriteCopy.failed), findsOneWidget);
    expect(_input(tester).text, _draft);
    // Fokus awal di "Pertahankan draf".
    final keep = tester.element(find.text(RewriteCopy.keep));
    expect(
      FocusManager.instance.primaryFocus!.context!
          .findAncestorWidgetOfExactType<ListTile>(),
      keep.findAncestorWidgetOfExactType<ListTile>(),
    );
  });

  final closers = <String, Future<void> Function(WidgetTester)>{
    'Pertahankan draf': (t) => t.tap(find.text(RewriteCopy.keep)),
    'ketuk di luar': (t) => t.tapAt(const Offset(20, 20)),
    'geser ke bawah': (t) => t.fling(_sheet, const Offset(0, 500), 1500),
    'back': (t) => t.binding.handlePopRoute(),
    'Escape': (t) => t.sendKeyEvent(LogicalKeyboardKey.escape),
  };
  for (final MapEntry(key: name, value: close) in closers.entries) {
    testWidgets('$name: draf utuh, tanpa kirim, fokus kembali', (tester) async {
      await _open(tester);
      await close(tester);
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(_input(tester).text, _draft);
      expect(_entries(tester), 1);
      expect(find.text(ChatCopy.rewriteHint), findsNothing);
      expect(_rewriteHasFocus(tester), isTrue);
    });
  }

  testWidgets('Ganti draf: kotak diisi + rewriteHint, tanpa kirim', (
    tester,
  ) async {
    await _open(tester);
    await tester.tap(find.text(RewriteCopy.replace));
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(_input(tester).text, _failedText);
    expect(find.text(ChatCopy.rewriteHint), findsOneWidget);
    expect(_entries(tester), 1);
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
      isTrue,
    );
  });

  testWidgets('ketuk ganda: satu sheet, satu aksi', (tester) async {
    await openSeededChat(tester, const [_failed]);
    await tester.enterText(find.byType(TextField), _draft);
    await tester.pump();
    await tester.tap(_rewrite);
    await tester.tap(_rewrite, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_sheet, findsOneWidget);
    await tester.tap(find.text(RewriteCopy.replace));
    await tester.tap(find.text(RewriteCopy.replace), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_sheet, findsNothing);
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(_input(tester).text, _failedText);
  });

  testWidgets('320 dp, teks 2,0: dua aksi terlihat, tanpa overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await openSeededChat(tester, const [_failed]);
    await tester.enterText(find.byType(TextField), _draft * 4);
    await tester.pump();
    await tester.ensureVisible(_rewrite);
    await tester.pumpAndSettle();
    await tester.tap(_rewrite);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final label in [RewriteCopy.keep, RewriteCopy.replace]) {
      final tile = find.widgetWithText(ListTile, label);
      expect(tester.getSize(tile).height, greaterThanOrEqualTo(56));
      expect(tester.getRect(tile).bottom, lessThanOrEqualTo(568));
      expect(find.text(label).hitTestable(), findsOneWidget);
    }
  });
}
