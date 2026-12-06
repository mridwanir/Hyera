import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/theme/app_tokens.dart';

import 'helpers/test_overrides.dart';

Future<void> _pump(WidgetTester tester, {bool signedIn = true}) async {
  final backend = TestBackend();
  if (signedIn) await tester.runAsync(backend.signIn);
  await tester.pumpWidget(
    ProviderScope(overrides: backend.overrides, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
}

void _view(
  WidgetTester tester,
  double scale, {
  double w = 360,
  double h = 640,
}) {
  tester.view.physicalSize = Size(w, h);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

void main() {
  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('text scale $scale: semua tab tanpa overflow (VQA-04)', (
      tester,
    ) async {
      _view(tester, scale);
      await _pump(tester);
      for (final label in ['Beranda', 'Chat', 'Pengaturan']) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$label @ $scale');
      }
    });

    testWidgets('text scale $scale: Pairing tanpa overflow', (tester) async {
      _view(tester, scale);
      await _pump(tester, signedIn: false);
      expect(tester.takeException(), isNull);
    });

    testWidgets('text scale $scale: judul kritis tetap terbaca', (
      tester,
    ) async {
      _view(tester, scale, h: 900);
      await _pump(tester);
      expect(find.textContaining('Selamat '), findsOneWidget);
      await tester.tap(find.text('Pengaturan').last);
      await tester.pumpAndSettle();
      expect(find.text('Tampilan'), findsOneWidget);
    });
  }

  testWidgets('label dan target sentuh di semua tab (VQA-05)', (tester) async {
    _view(tester, 1.0, h: 900);
    await _pump(tester);
    for (final label in ['Beranda', 'Chat', 'Pengaturan']) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }
  });

  testWidgets('semantics: sapaan = header; persona dekoratif tidak terbaca', (
    tester,
  ) async {
    _view(tester, 1.0, h: 900);
    final handle = tester.ensureSemantics();
    await _pump(tester);
    final greeting = find.textContaining('Selamat ');
    expect(tester.getSemantics(greeting).flagsCollection.isHeader, isTrue);
    // Persona hero/avatar tidak punya label semantics sendiri.
    expect(
      find.bySemanticsLabel(RegExp('persona|kelinci|bunny')),
      findsNothing,
    );
    handle.dispose();
  });

  testWidgets('reduced motion: durasi efektif nol (VQA-09)', (tester) async {
    late Duration normal;
    late Duration reduced;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            normal = SanctuaryMotion.resolve(context, SanctuaryMotion.micro);
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: Builder(
                builder: (context) {
                  reduced = SanctuaryMotion.resolve(
                    context,
                    SanctuaryMotion.micro,
                  );
                  return const SizedBox();
                },
              ),
            );
          },
        ),
      ),
    );
    expect(normal, SanctuaryMotion.micro);
    expect(reduced, Duration.zero);
  });

  testWidgets('tanpa animasi dekoratif yang berjalan terus di Beranda', (
    tester,
  ) async {
    _view(tester, 1.0, h: 900);
    await _pump(tester);
    // pumpAndSettle selesai = tidak ada loop; tidak ada ticker aktif.
    expect(tester.hasRunningAnimations, isFalse);
  });
}
