import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/backend/repository_providers.dart';
import 'package:hyera_app/core/session/pairing_code.dart';
import 'package:hyera_app/core/session/session_controller.dart';

import 'helpers/test_overrides.dart';

Future<SessionState> _settled(ProviderContainer c) async {
  c.read(sessionProvider);
  await Future<void>.delayed(Duration.zero);
  return c.read(sessionProvider);
}

void main() {
  test('tanpa token → signedOut', () async {
    final b = TestBackend();
    final c = ProviderContainer(overrides: b.overrides);
    addTearDown(c.dispose);
    expect((await _settled(c)).status, SessionStatus.signedOut);
  });

  test('token tersimpan → signedIn', () async {
    final b = TestBackend();
    await b.signIn();
    final c = ProviderContainer(overrides: b.overrides);
    addTearDown(c.dispose);
    expect((await _settled(c)).status, SessionStatus.signedIn);
  });

  test('pairing sukses menyimpan token dan masuk', () async {
    final b = TestBackend();
    final c = ProviderContainer(overrides: b.overrides);
    addTearDown(c.dispose);
    await _settled(c);
    final code = PairingCode.normalize(b.repo.issuePairingCode())!;
    await c.read(sessionProvider.notifier).pair(code: code, deviceName: 'HP');
    expect(c.read(sessionProvider).status, SessionStatus.signedIn);
    expect(await b.tokens.readAccessToken(), startsWith('hyr_'));
  });

  test('pairing gagal → tetap signedOut, token kosong', () async {
    final b = TestBackend();
    final c = ProviderContainer(overrides: b.overrides);
    addTearDown(c.dispose);
    await _settled(c);
    await expectLater(
      c.read(sessionProvider.notifier).pair(code: 'ZZZZZZZZ', deviceName: 'HP'),
      throwsA(isA<ApiFailure>()),
    );
    expect(c.read(sessionProvider).status, SessionStatus.signedOut);
    expect(await b.tokens.readAccessToken(), isNull);
  });

  test(
    '401 pada endpoint ber-auth → token dihapus, kembali signedOut',
    () async {
      final b = TestBackend();
      final r = await b.signIn();
      final c = ProviderContainer(overrides: b.overrides);
      addTearDown(c.dispose);
      await _settled(c);
      b.repo.revokeDevice(r.deviceId);
      await expectLater(
        c.read(hyeraRepositoryProvider).me(),
        throwsA(isA<ApiFailure>()),
      );
      final s = c.read(sessionProvider);
      expect(s.status, SessionStatus.signedOut);
      expect(s.notice, contains('pairing ulang'));
      expect(await b.tokens.readAccessToken(), isNull);
    },
  );

  test('logout online → server mencabut, token dihapus', () async {
    final b = TestBackend();
    await b.signIn();
    final c = ProviderContainer(overrides: b.overrides);
    addTearDown(c.dispose);
    await _settled(c);
    final confirmed = await c.read(sessionProvider.notifier).logout();
    expect(confirmed, isTrue);
    expect(b.repo.activeDeviceCount, 0);
    expect(c.read(sessionProvider).status, SessionStatus.signedOut);
    expect(await b.tokens.readAccessToken(), isNull);
  });

  test('logout offline → token lokal dihapus + instruksi CLI', () async {
    final b = TestBackend();
    await b.signIn();
    final c = ProviderContainer(overrides: b.overrides);
    addTearDown(c.dispose);
    await _settled(c);
    b.scenario = MockScenario.networkError;
    final confirmed = await c.read(sessionProvider.notifier).logout();
    expect(confirmed, isFalse);
    expect(b.repo.activeDeviceCount, 1); // server belum mencabut
    final s = c.read(sessionProvider);
    expect(s.status, SessionStatus.signedOut);
    expect(s.notice, contains('python -m gateway revoke'));
    expect(await b.tokens.readAccessToken(), isNull);
  });
}
