// app-v0.4.0 F1: format tampilan dari string desimal (tanpa double).
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/features/finance/domain/decimal_format.dart';

void main() {
  group('formatDecimal', () {
    test('pemisah ribuan titik, desimal koma, presisi tidak dikurangi', () {
      expect(formatDecimal('0'), '0');
      expect(formatDecimal('999'), '999');
      expect(formatDecimal('1000'), '1.000');
      expect(formatDecimal('7391846520'), '7.391.846.520');
      expect(formatDecimal('0.05000000'), '0,05000000');
      expect(formatDecimal('50.00'), '50,00');
      expect(formatDecimal('0.12345678'), '0,12345678');
    });

    test('negatif memakai tanda minus tipografis; -0 bukan negatif', () {
      expect(formatDecimal('-5.00'), '\u22125,00');
      expect(formatDecimal('-1234567'), '\u22121.234.567');
      expect(formatDecimal('-0'), '0');
      expect(formatDecimal('-0.00'), '0,00');
    });

    test('nol di depan dibuang; nominal besar tanpa float', () {
      expect(formatDecimal('007'), '7');
      // Di atas batas presisi double (2^53): tidak boleh bergeser.
      expect(formatDecimal('9007199254740993'), '9.007.199.254.740.993');
      expect(
        formatDecimal('123456789012345678901234567890'),
        '123.456.789.012.345.678.901.234.567.890',
      );
    });

    test('bukan desimal dikembalikan apa adanya', () {
      expect(formatDecimal('abc'), 'abc');
      expect(isDecimalString('1e5'), isFalse);
      expect(isDecimalString('1,5'), isFalse);
      expect(isDecimalString(''), isFalse);
      expect(isDecimalString('-1.5'), isTrue);
    });
  });

  group('formatAmount', () {
    test('IDR dan USD', () {
      expect(formatAmount('1234567', 'IDR'), 'Rp 1.234.567');
      expect(formatAmount('-400000', 'IDR'), '\u2212Rp 400.000');
      expect(formatAmount('50.00', 'USD'), 'USD 50,00');
      expect(formatAmount('3750.00', 'USD'), 'USD 3.750,00');
    });

    test('showPlus hanya untuk positif; nol tanpa tanda', () {
      expect(formatAmount('300000', 'IDR', showPlus: true), '+Rp 300.000');
      expect(formatAmount('0', 'IDR', showPlus: true), 'Rp 0');
      expect(formatAmount('-1', 'IDR', showPlus: true), '\u2212Rp 1');
    });
  });

  group('formatPercent', () {
    test('string persen apa adanya', () {
      expect(formatPercent('13.33'), '13,33%');
      expect(formatPercent('-5.00'), '\u22125,00%');
      expect(formatPercent('10.00', showSign: true), '+10,00%');
      expect(formatPercent('-20.00', showSign: true), '\u221220,00%');
      expect(formatPercent('0.00', showSign: true), '0,00%');
    });
  });

  group('DecimalText', () {
    test('nol aktual, positif, negatif ditentukan dari teks', () {
      expect(DecimalText.tryParse('0')!.isZero, isTrue);
      expect(DecimalText.tryParse('0.000')!.isZero, isTrue);
      expect(DecimalText.tryParse('-0.00')!.isZero, isTrue);
      expect(DecimalText.tryParse('0.01')!.isZero, isFalse);
      expect(DecimalText.tryParse('-0.01')!.isNegative, isTrue);
      expect(DecimalText.tryParse('5')!.isPositive, isTrue);
      expect(DecimalText.tryParse('x'), isNull);
    });
  });

  test('placeholder tersamar berpanjang tetap dan tanpa digit', () {
    for (final s in [
      Masked.idr,
      Masked.usd,
      Masked.percent,
      Masked.lot,
      Masked.coin,
      Masked.quantity,
      Masked.money('IDR'),
      Masked.money('USD'),
    ]) {
      expect(s.contains(RegExp(r'\d')), isFalse, reason: s);
    }
    expect(Masked.idr, 'Rp ••••');
    expect(Masked.usd, 'USD ••••');
    expect(Masked.percent, '••%');
  });
}
