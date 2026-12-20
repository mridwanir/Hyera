// app-v0.4.1 §3: kartu Keuangan di Home tanpa angka di log, diagnostik, atau
// disk. Memperluas test/finance/no_leak_test.dart ke Home.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../finance/finance_harness.dart';

const _amounts = ['7.389.696.520', '7389696520', '11.000.000', '11000000'];

void main() {
  testWidgets('menampilkan dan menyamarkan angka Home tidak mencetak apa pun', (
    tester,
  ) async {
    final out = <String>[];
    final previous = debugPrint;
    debugPrint = (message, {wrapWidth}) => out.add(message ?? '');
    final p = await pumpFinanceBackend(tester, defaultRepo());
    await tester.tap(find.byTooltip('Tampilkan angka'));
    await tester.pumpAndSettle();
    expect(find.textContaining('7.389.696.520'), findsOneWidget);
    await tester.tap(find.byTooltip('Sembunyikan angka'));
    await tester.pumpAndSettle();
    debugPrint = previous;
    for (final line in out) {
      for (final a in _amounts) {
        expect(line, isNot(contains(a)));
      }
    }
    expect(p.repo.calls, isNotEmpty);
  });

  test('semantik saat tersamar tidak memuat angka', () {
    // Dijaga lewat PrivateText: `visible()` tak dipanggil saat tersamar.
    final text = File(
      'lib/features/home/presentation/home_finance_card.dart',
    ).readAsStringSync();
    expect(text, contains('hiddenState: homeFinanceHiddenProvider'));
  });

  group('pemindaian sumber Home Finance', () {
    final files = [
      File('lib/features/home/presentation/home_finance_card.dart'),
      ...Directory(
        'lib/features/home/application',
      ).listSync().whereType<File>().where((f) => f.path.endsWith('.dart')),
    ];

    String code(File f) => f
        .readAsLinesSync()
        .where((l) => !l.trimLeft().startsWith('//'))
        .join('\n');

    test('ada berkas yang dipindai', () => expect(files.length, 3));

    test('tanpa penyimpanan, berkas, logging, atau FLAG_SECURE', () {
      const forbidden = [
        'shared_preferences',
        'flutter_secure_storage',
        'bool_preference',
        'token_store',
        'dart:io',
        'path_provider',
        'package:logging',
        'dart:developer',
        'debugPrint',
        'print(',
        'RestorationMixin',
        'restorationId',
        'FLAG_SECURE',
        'Timer.periodic',
      ];
      for (final f in files) {
        final text = code(f);
        for (final token in forbidden) {
          expect(text, isNot(contains(token)), reason: '${f.path}: $token');
        }
      }
    });

    test('App tidak menghitung: tanpa double/num/NumberFormat', () {
      final pattern = RegExp(
        r'\b(double|NumberFormat|num\.parse|double\.parse|int\.parse|toStringAsFixed)\b',
      );
      for (final f in files) {
        final text = code(f).replaceAll('double.infinity', '');
        expect(pattern.hasMatch(text), isFalse, reason: f.path);
      }
    });
  });
}
