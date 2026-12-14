// app-v0.1.5 Fase 1: F-APP-18 (pesan owner vs Hyera beda sekilas) dan
// F-APP-19 (Enter = baris baru; kirim hanya lewat tombol Kirim).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';

import 'helpers/test_overrides.dart';

Future<TestBackend> _openChat(
  WidgetTester tester, {
  MockScenario scenario = MockScenario.normal,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = const Size(720, 1560);
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  final backend = TestBackend(
    now: () => DateTime.utc(2026, 12, 7, 10),
    policy: const PollPolicy(
      initialDelay: Duration.zero,
      maxDelay: Duration.zero,
      maxAttempts: 6,
    ),
  );
  backend.scenario = scenario;
  await tester.runAsync(backend.signIn);
  await tester.pumpWidget(
    ProviderScope(overrides: backend.overrides, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(NavKeys.chat));
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    tester.view.reset();
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });
  return backend;
}

void main() {
  group('F-APP-19 composer', () {
    testWidgets('keyboard multiline: aksi Enter = newline, tanpa onSubmitted', (
      tester,
    ) async {
      await _openChat(tester);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.textInputAction, TextInputAction.newline);
      expect(field.keyboardType, TextInputType.multiline);
      expect(field.onSubmitted, isNull);
      expect(field.minLines, 1);
      expect(field.maxLines, greaterThan(1));
    });

    testWidgets('Enter di keyboard HP tidak mengirim pesan', (tester) async {
      final b = await _openChat(tester);
      await tester.showKeyboard(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'Baris satu');
      await tester.testTextInput.receiveAction(TextInputAction.newline);
      await tester.pumpAndSettle();
      expect(b.repo.storedMessageCount, 0);
      expect(find.byType(UserBubble), findsNothing);
      // Draf tetap di composer.
      expect(find.text('Baris satu'), findsWidgets);
    });

    testWidgets('teks multibaris terkirim utuh hanya lewat tombol Kirim', (
      tester,
    ) async {
      final b = await _openChat(tester);
      await tester.enterText(find.byType(TextField), 'Baris satu\nBaris dua');
      await tester.pump();
      expect(b.repo.storedMessageCount, 0);
      await tester.tap(find.byTooltip('Kirim'));
      await tester.pumpAndSettle();
      expect(b.repo.storedMessageCount, 1);
      expect(
        find.descendant(
          of: find.byType(UserBubble),
          matching: find.text('Baris satu\nBaris dua'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('composer tumbuh sampai batas lalu berhenti (isi bergulir)', (
      tester,
    ) async {
      await _openChat(tester);
      final field = find.byType(TextField);
      Future<double> heightFor(int lines) async {
        await tester.enterText(
          field,
          List.generate(lines, (i) => 'Baris ${i + 1}').join('\n'),
        );
        await tester.pumpAndSettle();
        return tester.getSize(field).height;
      }

      final one = await heightFor(1);
      final two = await heightFor(2);
      final atMax = await heightFor(tester.widget<TextField>(field).maxLines!);
      final over = await heightFor(20);
      expect(two, greaterThan(one));
      expect(atMax, greaterThan(two));
      expect(over, atMax);
    });
  });

  group('F-APP-18 pesan owner vs Hyera', () {
    for (final b in Brightness.values) {
      testWidgets('tata letak, label, dan kontras AA (${b.name})', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await _openChat(tester, brightness: b);
        final long = List.filled(30, 'kata').join(' ');
        await tester.enterText(find.byType(TextField), long);
        await tester.pump();
        await tester.tap(find.byTooltip('Kirim'));
        await tester.pumpAndSettle();

        final list = tester.getRect(find.byType(ListView));
        final user = tester.getRect(
          find.descendant(
            of: find.byType(UserBubble),
            matching: find.byType(DecoratedBox),
          ),
        );
        final assistant = tester.getRect(find.byType(AssistantMessage));

        // User rata kanan dan tidak memenuhi lebar (maks ~85%).
        expect(user.width, lessThanOrEqualTo(list.width * 0.85));
        expect(list.right - user.right, lessThan(list.width * 0.1));
        expect(user.left - list.left, greaterThan(list.width * 0.1));
        // Hyera rata kiri, dengan nama pengirim di bawah pesan user.
        expect(assistant.left - list.left, lessThan(list.width * 0.1));
        expect(assistant.top, greaterThan(user.bottom));
        expect(
          find.descendant(
            of: find.byType(AssistantMessage),
            matching: find.text(assistantSenderLabel),
          ),
          findsOneWidget,
        );

        // Gelembung user berwarna (tinted), beda dari latar layar.
        final box = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byType(UserBubble),
            matching: find.byType(DecoratedBox),
          ),
        );
        final color = (box.decoration as BoxDecoration).color;
        final scheme = Theme.of(
          tester.element(find.byType(UserBubble)),
        ).colorScheme;
        expect(color, scheme.primaryContainer);
        expect(color, isNot(scheme.surface));
        expect((box.decoration as BoxDecoration).border, isNotNull);

        // Label semantik pengirim untuk pembaca layar.
        expect(
          find.bySemanticsLabel(RegExp('^$userMessageSemantics')),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(RegExp('^$assistantMessageSemantics')),
          findsOneWidget,
        );

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  });
}
