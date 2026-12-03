import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/api/dio_client.dart';
import 'package:hyera_app/core/api/token_store.dart';
import 'package:hyera_app/core/backend/http_hyera_repository.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/core/config/app_config.dart';

import '../helpers/fake_server_adapter.dart';

const _token = 'hyr_tokenUjiSintetis';
const _enroll = 'POST /api/v1/auth/enroll';
const _me = 'GET /api/v1/me';
const _logout = 'POST /api/v1/auth/logout';

const _request = EnrollRequest(
  pairingCode: 'ABCD2345',
  deviceName: 'HP Demo',
  appVersion: 'app-v0.1.3',
);

({HttpHyeraRepository repo, FakeServerAdapter server, Dio dio}) _setup(
  Map<String, Object Function(RequestOptions)> routes, {
  String? token = _token,
}) {
  final server = FakeServerAdapter(routes);
  final tokens = InMemoryTokenStore();
  if (token != null) tokens.writeAccessToken(token);
  final dio = buildHyeraDio(
    const AppConfig(apiBaseUrl: 'https://gw.example.test'),
    tokenStore: tokens,
    adapter: server,
  );
  return (repo: HttpHyeraRepository(dio), server: server, dio: dio);
}

Object Function(RequestOptions) _ok(
  String name, [
  int status = 200,
  Map<String, String> headers = const {},
]) =>
    (_) => FakeReply(status, fixture(name), headers: headers);

TypeMatcher<ApiFailure> _failure(String code) =>
    isA<ApiFailure>().having((f) => f.code, 'code', code);

void main() {
  group('POST /api/v1/auth/enroll', () {
    test('valid → token, device_id, expires_at; tanpa Bearer', () async {
      final s = _setup({_enroll: _ok('enroll_ok.json')});
      final r = await s.repo.enroll(_request);
      expect(r.accessToken, startsWith('hyr_'));
      expect(r.deviceId, isNotEmpty);
      expect(r.expiresAt, DateTime.utc(2027, 3, 4, 3));
      expect(r.toString(), isNot(contains('hyr_')));

      final req = s.server.requests.single;
      expect(req.headers.containsKey('Authorization'), isFalse);
      expect(req.data, {
        'pairing_code': 'ABCD2345',
        'device_name': 'HP Demo',
        'platform': 'android',
        'app_version': 'app-v0.1.3',
      });
    });

    test('401 pairing_invalid dibedakan dari unauthorized', () async {
      final s = _setup({_enroll: _ok('error_pairing_invalid.json', 401)});
      await expectLater(
        s.repo.enroll(_request),
        throwsA(
          _failure(
            'pairing_invalid',
          ).having((f) => f.safeMessage, 'msg', 'Kode pairing tidak valid.'),
        ),
      );
    });

    test('409 device_limit', () async {
      final s = _setup({_enroll: _ok('error_device_limit.json', 409)});
      await expectLater(
        s.repo.enroll(_request),
        throwsA(
          _failure('device_limit').having((f) => f.retryable, 'r', false),
        ),
      );
    });

    test('429 rate_limited membawa Retry-After', () async {
      final s = _setup({
        _enroll: _ok('error_rate_limited.json', 429, {'retry-after': '900'}),
      });
      await expectLater(
        s.repo.enroll(_request),
        throwsA(
          _failure('rate_limited')
              .having(
                (f) => f.retryAfter,
                'retryAfter',
                const Duration(seconds: 900),
              )
              .having((f) => f.retryable, 'retryable', isTrue),
        ),
      );
    });

    test('429 tanpa/rusak Retry-After → retryAfter null', () async {
      final s = _setup({
        _enroll: _ok('error_rate_limited.json', 429, {'retry-after': 'nanti'}),
      });
      await expectLater(
        s.repo.enroll(_request),
        throwsA(
          _failure('rate_limited').having((f) => f.retryAfter, 'ra', isNull),
        ),
      );
    });

    final invalid = {
      'access_token hilang': 'enroll_missing_token.json',
      'token_type bukan Bearer': 'enroll_wrong_token_type.json',
      'device_id bertipe salah': 'enroll_wrong_type.json',
    };
    invalid.forEach((name, file) {
      test('$name → invalid_response', () async {
        final s = _setup({_enroll: _ok(file)});
        await expectLater(
          s.repo.enroll(_request),
          throwsA(_failure('invalid_response')),
        );
      });
    });

    test('versi kontrak tidak dikenal', () async {
      final s = _setup({_enroll: _ok('enroll_unknown_version.json')});
      await expectLater(
        s.repo.enroll(_request),
        throwsA(_failure('unsupported_contract_version')),
      );
    });
  });

  group('GET /api/v1/me', () {
    test('valid → device info; Bearer terpasang', () async {
      final s = _setup({_me: _ok('me_ok.json')});
      final me = await s.repo.me();
      expect(me.device.deviceId, startsWith('0d3f2a10'));
      expect(me.device.enrolledAt, DateTime.utc(2026, 12, 4, 3));
      expect(me.capabilities.textChat, isFalse);
      expect(
        s.server.requests.single.headers['Authorization'],
        'Bearer $_token',
      );
    });

    test('device hilang → invalid_response', () async {
      final s = _setup({_me: _ok('me_missing_device.json')});
      await expectLater(s.repo.me(), throwsA(_failure('invalid_response')));
    });

    test('expires_at bukan ISO 8601 → invalid_response', () async {
      final s = _setup({_me: _ok('me_bad_expires.json')});
      await expectLater(s.repo.me(), throwsA(_failure('invalid_response')));
    });

    test('401 → unauthorized, token tidak bocor', () async {
      final s = _setup({_me: _ok('error_unauthorized.json', 401)});
      try {
        await s.repo.me();
        fail('harus gagal');
      } on ApiFailure catch (f) {
        expect(f.code, 'unauthorized');
        expect(f.toString(), isNot(contains(_token)));
        expect(f.safeMessage, isNot(contains(_token)));
      }
    });

    test('tanpa token → ditolak sebelum request keluar', () async {
      final s = _setup({_me: _ok('me_ok.json')}, token: null);
      await expectLater(s.repo.me(), throwsA(_failure('unauthorized')));
      expect(s.server.requests, isEmpty);
    });
  });

  group('POST /api/v1/auth/logout', () {
    test('valid → logged_out; Bearer terpasang', () async {
      final s = _setup({_logout: _ok('logout_ok.json')});
      await s.repo.logout();
      expect(
        s.server.requests.single.headers['Authorization'],
        'Bearer $_token',
      );
    });

    test('status lain → invalid_response', () async {
      final s = _setup({_logout: _ok('logout_wrong_status.json')});
      await expectLater(s.repo.logout(), throwsA(_failure('invalid_response')));
    });

    test('401 → unauthorized', () async {
      final s = _setup({_logout: _ok('error_unauthorized.json', 401)});
      await expectLater(s.repo.logout(), throwsA(_failure('unauthorized')));
    });
  });

  group('Bearer hanya ke endpoint ber-auth di origin yang dikonfigurasi', () {
    test('health tidak membawa Authorization', () async {
      final s = _setup({'GET /api/v1/health': _ok('health_ok.json')});
      await s.repo.health();
      expect(
        s.server.requests.single.headers.containsKey('Authorization'),
        isFalse,
      );
    });

    test('URL absolut ke host lain → ditolak, token tidak dikirim', () async {
      final s = _setup({_me: _ok('me_ok.json')});
      await expectLater(
        s.dio.get<String>('https://evil.example.test/api/v1/me'),
        throwsA(
          isA<DioException>().having(
            (e) => (e.error as ApiFailure?)?.code,
            'code',
            'client_error',
          ),
        ),
      );
      expect(s.server.requests, isEmpty);
    });

    test('Authorization buatan pemanggil di endpoint publik dibuang', () async {
      final s = _setup({'GET /api/v1/health': _ok('health_ok.json')});
      await s.dio.get<String>(
        '/api/v1/health',
        options: Options(headers: {'Authorization': 'Bearer palsu'}),
      );
      expect(
        s.server.requests.single.headers.containsKey('Authorization'),
        isFalse,
      );
    });

    test('error ber-auth tidak menyimpan header Authorization', () async {
      final s = _setup({_me: _ok('error_unauthorized.json', 401)});
      try {
        await s.dio.get<String>('/api/v1/me');
        fail('harus gagal');
      } on DioException catch (e) {
        expect(e.requestOptions.headers.containsKey('Authorization'), isFalse);
        expect(e.response, isNull);
      }
    });
  });
}
