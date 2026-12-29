// app-v0.4.2 FV-01: helper geometri teraudit (FIN-QA-52/58/63/84/95).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/features/finance/presentation/visual_scale.dart';

double? _r(String? amount, VisualDomain? d) =>
    VisualScale.ratio(amount, d)?.valueForTest;

void main() {
  group('ratio (V1/V2/V6)', () {
    final domain = VisualDomain.maxOf(['100', '25', '50.5']);

    test('domain = nilai terbesar; rasio proporsional', () {
      expect(_r('100', domain), 1.0);
      expect(_r('25', domain), closeTo(0.25, 1e-12));
      expect(_r('50.5', domain), closeTo(0.505, 1e-12));
    });

    test('nol aktual → 0 (track kosong), bukan null', () {
      expect(_r('0', domain), 0.0);
      expect(_r('0.00', domain), 0.0);
      expect(_r('-0', domain), 0.0);
    });

    test('null, rusak, atau tidak terbaca → null (bukan 0)', () {
      for (final bad in [null, '', 'abc', '1e5', '1,5', 'Rp 5', ' 5', '--5']) {
        expect(VisualScale.ratio(bad, domain), isNull, reason: '$bad');
      }
    });

    test('negatif → null (tanpa batang)', () {
      expect(VisualScale.ratio('-1', domain), isNull);
      expect(VisualScale.ratio('-0.01', domain), isNull);
    });

    test('domain null → null', () {
      expect(VisualScale.ratio('10', null), isNull);
      expect(VisualDomain.maxOf([null, 'x', '-5']), isNull);
      expect(VisualDomain.maxOf(const []), isNull);
    });

    test('domain mengabaikan nilai tidak valid dan negatif', () {
      final d = VisualDomain.maxOf(['x', '-999', null, '40', '10']);
      expect(_r('40', d), 1.0);
      expect(_r('10', d), closeTo(0.25, 1e-12));
    });

    test('domain nol: tidak ada NaN/tak hingga', () {
      final d = VisualDomain.maxOf(['0', '0.0']);
      expect(d, isNotNull);
      expect(_r('0', d), 0.0);
      expect(_r('5', d), 1.0); // di luar domain → dijepit
    });

    test('ekstrem: ratusan digit dan nilai kecil tidak overflow', () {
      final huge = '9' * 400;
      final tiny = '0.${'0' * 400}1';
      final d = VisualDomain.maxOf([huge, '1', tiny]);
      expect(_r(huge, d), 1.0);
      final one = _r('1', d)!;
      expect(one.isFinite, isTrue);
      expect(one, inInclusiveRange(0.0, 1.0));
      expect(_r(tiny, d), 0.0);
      // Nilai lebih besar dari domain dijepit ke 1.
      expect(_r(huge, VisualDomain.maxOf(['1'])), 1.0);
      for (final v in [
        huge,
        '1',
        tiny,
        '0',
        '123456789012345678901234567890',
      ]) {
        final r = _r(v, d)!;
        expect(r.isNaN || r.isInfinite, isFalse);
        expect(r, inInclusiveRange(0.0, 1.0));
      }
    });

    test('presisi desimal panjang tetap terurai', () {
      final d = VisualDomain.maxOf(['0.50000000', '0.25000000']);
      expect(_r('0.25000000', d), closeTo(0.5, 1e-12));
    });
  });

  group('divergent (V4)', () {
    final domain = VisualDomain.maxAbsOf(['10.00', '-20.00', null, 'x']);

    test('domain = |persen| terbesar, tanda diabaikan', () {
      final up = VisualScale.divergent('10.00', domain)!;
      final down = VisualScale.divergent('-20.00', domain)!;
      expect(up.negative, isFalse);
      expect(up.magnitude.valueForTest, closeTo(0.5, 1e-12));
      expect(down.negative, isTrue);
      expect(down.magnitude.valueForTest, 1.0);
    });

    test('nol aktual: tanpa arah dan panjang 0; -0 bukan negatif', () {
      final z = VisualScale.divergent('0.00', domain)!;
      expect(z.negative, isFalse);
      expect(z.magnitude.valueForTest, 0.0);
      expect(VisualScale.divergent('-0', domain)!.negative, isFalse);
    });

    test('null, rusak → null; domain null → null', () {
      expect(VisualScale.divergent(null, domain), isNull);
      expect(VisualScale.divergent('abc', domain), isNull);
      expect(VisualScale.divergent('5', null), isNull);
      expect(VisualDomain.maxAbsOf([null, 'x']), isNull);
    });

    test('domain nol dan ekstrem tidak menghasilkan NaN', () {
      final zero = VisualDomain.maxAbsOf(['0', '0.00']);
      expect(VisualScale.divergent('0', zero)!.magnitude.valueForTest, 0.0);
      final huge = '9' * 400;
      final d = VisualDomain.maxAbsOf([huge, '-$huge']);
      final r = VisualScale.divergent('-$huge', d)!.magnitude.valueForTest;
      expect(r, 1.0);
    });
  });

  group('donut (V3)', () {
    test('bagian terhadap total server; tanpa segmen penyeimbang', () {
      final s = VisualScale.donut(first: '30', second: '20', total: '100')!;
      expect(s.first.valueForTest, closeTo(0.3, 1e-12));
      expect(s.second.valueForTest, closeTo(0.2, 1e-12));
    });

    test('satu kelompok nol → satu segmen; keduanya nol → cincin kosong', () {
      final one = VisualScale.donut(first: '0', second: '50', total: '50')!;
      expect(one.first.valueForTest, 0.0);
      expect(one.second.valueForTest, 1.0);
      final none = VisualScale.donut(first: '0', second: '0', total: '0')!;
      expect(none.first.valueForTest, 0.0);
      expect(none.second.valueForTest, 0.0);
    });

    test('null/rusak/negatif → null (fallback teks)', () {
      expect(VisualScale.donut(first: null, second: '1', total: '2'), isNull);
      expect(VisualScale.donut(first: '1', second: 'x', total: '2'), isNull);
      expect(VisualScale.donut(first: '-1', second: '1', total: '2'), isNull);
      expect(VisualScale.donut(first: '1', second: '1', total: null), isNull);
    });

    test(
      'tidak konsisten → null: total nol tapi kelompok tidak, atau lebih',
      () {
        expect(VisualScale.donut(first: '1', second: '0', total: '0'), isNull);
        expect(
          VisualScale.donut(first: '80', second: '80', total: '100'),
          isNull,
        );
      },
    );

    test('ekstrem tidak NaN', () {
      final huge = '9' * 400;
      final s = VisualScale.donut(first: huge, second: '0', total: huge)!;
      expect(s.first.valueForTest, 1.0);
      expect(s.second.valueForTest, 0.0);
    });
  });

  group('VisualRatio tidak punya jalur ke teks', () {
    test('toString tidak memuat nilai', () {
      final r = VisualScale.ratio('50', VisualDomain.maxOf(['100']))!;
      expect('$r', isNot(contains('0.5')));
      expect('$r', 'VisualRatio');
    });

    test('tak ada berkas lib selain visual_scale yang membaca nilai rasio', () {
      final files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => !f.path.endsWith('visual_scale.dart'));
      for (final f in files) {
        final text = f.readAsStringSync();
        expect(text, isNot(contains('valueForTest')), reason: f.path);
        expect(text, isNot(contains('._v')), reason: f.path);
      }
    });

    test('rasio tidak dipakai di Text/Semantics/label pada berkas lain', () {
      final files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => !f.path.endsWith('visual_scale.dart'));
      final names = RegExp(
        r'(Text\(|Semantics\(|label:|semanticsLabel|tooltip:)[^;]*'
        r'(VisualRatio|DivergentRatio|DonutShares)',
      );
      for (final f in files) {
        expect(names.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
      }
    });
  });

  test('visual_scale.dart tidak mengimpor penyimpanan/log/berkas', () {
    final text = File(
      'lib/features/finance/presentation/visual_scale.dart',
    ).readAsLinesSync().where((l) => !l.trimLeft().startsWith('//')).join('\n');
    for (final t in const [
      'dart:io',
      'shared_preferences',
      'flutter_secure_storage',
      'path_provider',
      'dart:developer',
      'debugPrint',
      'print(',
      'FLAG_SECURE',
      'AnimationController',
      'Ticker',
      'AnimatedBuilder',
    ]) {
      expect(text, isNot(contains(t)), reason: t);
    }
  });
}
