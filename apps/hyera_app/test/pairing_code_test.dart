import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/session/pairing_code.dart';

void main() {
  group('normalize (input manual)', () {
    final ok = {
      'ABCD-2345': 'ABCD2345',
      'abcd 2345': 'ABCD2345',
      ' ab-cd-23-45 ': 'ABCD2345',
      'IL0O-ZZZZ': '1100ZZZZ', // I/L → 1, O → 0 (Crockford)
    };
    ok.forEach((input, expected) {
      test('"$input" → $expected', () {
        expect(PairingCode.normalize(input), expected);
      });
    });

    for (final bad in ['', 'ABC-234', 'ABCD-23456', 'ABCU-2345', 'ABC#-2345']) {
      test('ditolak: "$bad"', () => expect(PairingCode.normalize(bad), isNull));
    }
  });

  group('fromQr', () {
    test('hyera-pair:v1:<KODE> diterima (dengan/tanpa strip)', () {
      expect(PairingCode.fromQr('hyera-pair:v1:ABCD2345'), 'ABCD2345');
      expect(PairingCode.fromQr('hyera-pair:v1:ABCD-2345'), 'ABCD2345');
      expect(PairingCode.fromQr('  hyera-pair:v1:ABCD2345\n'), 'ABCD2345');
    });

    for (final bad in [
      'https://example.test/hyera-pair:v1:ABCD2345',
      'hyera-pair:v2:ABCD2345',
      'hyera-pair:v1:abcd2345',
      'hyera-pair:v1:ABCU2345',
      'hyera-pair:v1:ABCD2345?x=1',
      'hyera-pair:v1:ABCD234',
      'WIFI:S:demo;T:WPA;P:x;;',
    ]) {
      test(
        'QR lain ditolak: $bad',
        () => expect(PairingCode.fromQr(bad), isNull),
      );
    }
  });

  test('display', () {
    expect(PairingCode.display('ABCD2345'), 'ABCD-2345');
  });
}
