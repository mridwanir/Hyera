import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/api/dio_client.dart';
import 'package:hyera_app/core/api/token_store.dart';
import 'package:hyera_app/core/backend/http_hyera_repository.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/core/config/app_config.dart';

import 'helpers/fake_server_adapter.dart';

const _id = '22222222-2222-4222-8222-222222222222';
const _hist = 'GET /api/v1/conversations/personal-default/messages';

({HttpHyeraRepository repo, FakeServerAdapter server}) _setup(
  Map<String, Object Function(RequestOptions)> routes,
) {
  final server = FakeServerAdapter(routes);
  final tokens = InMemoryTokenStore()..writeAccessToken('hyr_tokenUjiSintetis');
  final dio = buildHyeraDio(
    const AppConfig(apiBaseUrl: 'https://gw.example.test'),
    tokenStore: tokens,
    adapter: server,
  );
  return (repo: HttpHyeraRepository(dio), server: server);
}

Object Function(RequestOptions) _ok(String name, [int status = 200]) =>
    (_) => FakeReply(status, fixture(name));

TypeMatcher<ApiFailure> _failure(String code) =>
    isA<ApiFailure>().having((f) => f.code, 'code', code);

void main() {
  test('cancelJob: POST /jobs/{id}/cancel dengan Bearer, tanpa body', () async {
    final s = _setup({
      'POST /api/v1/jobs/$_id/cancel': _ok('v1_cancel_ok.json'),
    });
    final r = await s.repo.cancelJob(_id);
    expect(r.status, JobStatus.cancelRequested);
    final req = s.server.requests.single;
    expect(req.headers['Authorization'], 'Bearer hyr_tokenUjiSintetis');
    expect(req.headers.containsKey('Idempotency-Key'), isFalse);
  });

  test('cancelJob: respons rusak → invalid_response', () async {
    final s = _setup({
      'POST /api/v1/jobs/$_id/cancel': _ok(
        'v1_cancel_invalid_missing_status.json',
      ),
    });
    await expectLater(
      s.repo.cancelJob(_id),
      throwsA(_failure('invalid_response')),
    );
  });

  test('listMessages: query limit/before, dua halaman', () async {
    final s = _setup({
      _hist: (o) => o.queryParameters.containsKey('before')
          ? FakeReply(200, fixture('v1_history_page2.json'))
          : FakeReply(200, fixture('v1_history_page1.json')),
    });
    final p1 = await s.repo.listMessages(limit: 2);
    expect(p1.nextCursor, 'cursor-opak-halaman-2');
    final p2 = await s.repo.listMessages(limit: 2, before: p1.nextCursor);
    expect(p2.nextCursor, isNull);
    expect(s.server.requests[0].queryParameters, {'limit': 2});
    expect(s.server.requests[1].queryParameters, {
      'limit': 2,
      'before': 'cursor-opak-halaman-2',
    });
  });

  test('listMessages: limit dibatasi 1–50', () async {
    final s = _setup({_hist: _ok('v1_history_empty.json')});
    await s.repo.listMessages(limit: 500);
    await s.repo.listMessages(limit: 0);
    expect(s.server.requests[0].queryParameters['limit'], 50);
    expect(s.server.requests[1].queryParameters['limit'], 1);
  });

  test('listMessages: halaman kosong dan respons tidak valid', () async {
    var s = _setup({_hist: _ok('v1_history_empty.json')});
    expect((await s.repo.listMessages()).items, isEmpty);
    s = _setup({_hist: _ok('v1_history_invalid_no_items.json')});
    await expectLater(
      s.repo.listMessages(),
      throwsA(_failure('invalid_response')),
    );
  });

  group('pemetaan error submit (fixture §4.6)', () {
    final cases = <(String, int, String, bool)>[
      (
        'v1_error_409_idempotency_conflict.json',
        409,
        'idempotency_conflict',
        false,
      ),
      ('v1_error_413_payload_too_large.json', 413, 'payload_too_large', false),
      ('v1_error_422_invalid_request.json', 422, 'invalid_request', false),
      ('v1_error_429_rate_limited.json', 429, 'rate_limited', true),
      ('v1_error_503_chat_unavailable.json', 503, 'chat_unavailable', false),
    ];
    for (final (file, status, code, retryable) in cases) {
      test('$status → $code', () async {
        final s = _setup({
          'POST /api/v1/messages': (_) => FakeReply(
            status,
            fixture(file),
            headers: status == 429 ? {'Retry-After': '9'} : const {},
          ),
        });
        try {
          await s.repo.submitMessage(
            const SubmitMessageRequest(
              clientMessageId: 'msg-0123456789abcdef',
              text: 'x',
            ),
          );
          fail('harus gagal');
        } on ApiFailure catch (f) {
          expect(f.code, code);
          expect(f.retryable, retryable);
          expect(f.httpStatus, status);
          if (status == 429) expect(f.retryAfter, const Duration(seconds: 9));
        }
      });
    }
  });

  test('submit dengan reply_to_message_id dikirim apa adanya', () async {
    final s = _setup({
      'POST /api/v1/messages': _ok('v1_message_accepted.json', 202),
    });
    await s.repo.submitMessage(
      const SubmitMessageRequest(
        clientMessageId: 'msg-0123456789abcdef',
        text: 'ya',
        replyToMessageId: 'aaaaaaaa-0000-4000-8000-000000000004',
      ),
    );
    final body = s.server.requests.single.data as Map<String, Object?>;
    expect(body['text'], 'ya');
    expect(body['reply_to_message_id'], 'aaaaaaaa-0000-4000-8000-000000000004');
    expect(body.keys, {
      'client_message_id',
      'conversation_id',
      'type',
      'text',
      'reply_to_message_id',
    });
  });
}
