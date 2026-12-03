import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/core/session/pairing_code.dart';

import 'helpers/test_overrides.dart';

TypeMatcher<ApiFailure> _failure(String code) =>
    isA<ApiFailure>().having((f) => f.code, 'code', code);

EnrollRequest _req(String code) => EnrollRequest(
  pairingCode: PairingCode.normalize(code)!,
  deviceName: 'HP Uji',
  appVersion: 'test',
);

void main() {
  late DateTime now;
  late TestBackend b;

  setUp(() {
    now = DateTime.utc(2026, 12, 4, 10);
    b = TestBackend(now: () => now);
  });

  test('kode benar → token; kode sekali pakai', () async {
    final code = b.repo.issuePairingCode();
    final r = await b.repo.enroll(_req(code));
    expect(r.accessToken, startsWith('hyr_'));
    await expectLater(
      b.repo.enroll(_req(code)),
      throwsA(_failure('pairing_invalid')),
    );
  });

  test('kode salah → pairing_invalid', () async {
    b.repo.issuePairingCode('ABCD-2345');
    await expectLater(
      b.repo.enroll(_req('ZZZZ-ZZZZ')),
      throwsA(_failure('pairing_invalid')),
    );
  });

  test('5 percobaan salah → kode hangus', () async {
    b.repo.issuePairingCode('ABCD-2345');
    for (var i = 0; i < 5; i++) {
      await expectLater(
        b.repo.enroll(_req('ZZZZ-ZZZZ')),
        throwsA(_failure('pairing_invalid')),
      );
    }
    await expectLater(
      b.repo.enroll(_req('ABCD-2345')),
      throwsA(_failure('pairing_invalid')),
    );
  });

  test('kode kedaluwarsa setelah 10 menit', () async {
    final code = b.repo.issuePairingCode();
    now = now.add(const Duration(minutes: 10));
    await expectLater(
      b.repo.enroll(_req(code)),
      throwsA(_failure('pairing_invalid')),
    );
  });

  test('maks 2 perangkat → device_limit; kode tidak terpakai', () async {
    await b.signIn();
    await b.signIn();
    final code = b.repo.issuePairingCode();
    await expectLater(
      b.repo.enroll(_req(code)),
      throwsA(_failure('device_limit')),
    );
    expect(b.repo.activeDeviceCount, 2);
  });

  test('me dengan token valid; logout mencabut token', () async {
    await b.signIn(deviceName: 'HP Owner');
    final me = await b.repo.me();
    expect(me.device.deviceName, 'HP Owner');
    await b.repo.logout();
    await expectLater(b.repo.me(), throwsA(_failure('unauthorized')));
    expect(b.repo.activeDeviceCount, 0);
  });

  test('revoke dari "CLI" → 401 pada request berikutnya', () async {
    final r = await b.signIn();
    b.repo.revokeDevice(r.deviceId);
    await expectLater(b.repo.me(), throwsA(_failure('unauthorized')));
  });

  test('token kedaluwarsa (90 hari) → 401', () async {
    await b.signIn();
    now = now.add(const Duration(days: 90));
    await expectLater(b.repo.me(), throwsA(_failure('unauthorized')));
  });

  test('tanpa token → 401', () async {
    await expectLater(b.repo.me(), throwsA(_failure('unauthorized')));
  });

  test('enroll > 10 per 15 menit → 429 dengan Retry-After', () async {
    for (var i = 0; i < 10; i++) {
      await expectLater(
        b.repo.enroll(_req('ZZZZ-ZZZZ')),
        throwsA(_failure('pairing_invalid')),
      );
    }
    await expectLater(
      b.repo.enroll(_req('ZZZZ-ZZZZ')),
      throwsA(
        _failure('rate_limited').having(
          (f) => f.retryAfter,
          'retryAfter',
          const Duration(minutes: 15),
        ),
      ),
    );
  });

  test('skenario rate limit → 429', () async {
    b.scenario = MockScenario.rateLimited;
    await expectLater(b.repo.health(), throwsA(_failure('rate_limited')));
  });
}
