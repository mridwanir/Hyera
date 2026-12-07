import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/backend/models.dart';

import '../helpers/fake_server_adapter.dart';

Map<String, Object?> _json(String name) =>
    jsonDecode(fixture(name)) as Map<String, Object?>;

Job _job(String name) => Job.fromJson(_json(name));

void main() {
  group('202 submit (§4.1)', () {
    test('accepted: queued + status_url relatif', () {
      final a = JobAccepted.fromJson(_json('v1_message_accepted.json'));
      expect(a.status, JobStatus.queued);
      expect(a.statusUrl, startsWith('/api/v1/jobs/'));
      expect(a.jobId, '22222222-2222-4222-8222-222222222222');
    });

    test('replay: sama persis kecuali status', () {
      final a = JobAccepted.fromJson(_json('v1_message_accepted.json'));
      final b = JobAccepted.fromJson(_json('v1_message_replay_running.json'));
      expect(b.requestId, a.requestId);
      expect(b.messageId, a.messageId);
      expect(b.jobId, a.jobId);
      expect(b.status, JobStatus.running);
    });
  });

  group('status job (§4.2, §7)', () {
    test(
      'queued/running/cancel_requested: lanjut polling, ada retry_after',
      () {
        for (final (f, s, ms) in [
          ('v1_job_queued.json', JobStatus.queued, 800),
          ('v1_job_running.json', JobStatus.running, 2000),
          ('v1_job_cancel_requested.json', JobStatus.cancelRequested, 800),
        ]) {
          final j = _job(f);
          expect(j.status, s);
          expect(j.status.stopsPolling, isFalse);
          expect(j.retryAfterMs, ms);
          expect(j.outcomeUnknown, isFalse);
        }
      },
    );

    test('succeeded: result, source_status null tidak dikarang', () {
      final j = _job('v1_job_succeeded.json');
      expect(j.result?.sourceStatus, 'ok');
      expect(j.status.stopsPolling, isTrue);
      expect(
        _job('v1_job_succeeded_null_source.json').result?.sourceStatus,
        isNull,
      );
    });

    test('partial membawa result', () {
      final j = _job('v1_job_partial.json');
      expect(j.status, JobStatus.partial);
      expect(j.result?.sourceStatus, 'partial');
    });

    test('awaiting_confirmation: result + confirmation, polling berhenti', () {
      final j = _job('v1_job_awaiting_confirmation.json');
      expect(j.status, JobStatus.awaitingConfirmation);
      expect(j.status.stopsPolling, isTrue);
      final c = j.confirmation!;
      expect(c.summary, 'Pengeluaran Contoh Rp10.000');
      expect(c.actionType, 'cashflow_write');
      expect(c.expiresAt, DateTime.utc(2026, 12, 7, 10, 30));
      expect(c.confirmationId, isNotNull);
      expect(c.isExpiredAt(DateTime.utc(2026, 12, 7, 10, 29, 59)), isFalse);
      expect(c.isExpiredAt(DateTime.utc(2026, 12, 7, 10, 30)), isTrue);
    });

    test('cancelled: tanpa dan dengan outcome_unknown', () {
      final a = _job('v1_job_cancelled.json');
      expect(a.error?.code, 'cancelled');
      expect(a.outcomeUnknown, isFalse);
      final b = _job('v1_job_cancelled_outcome_unknown.json');
      expect(b.outcomeUnknown, isTrue);
    });

    test('failed per kode: core_unavailable, job_timeout, core_error', () {
      final u = _job('v1_job_failed_core_unavailable.json');
      expect(
        (u.error!.code, u.error!.retryable, u.outcomeUnknown),
        ('core_unavailable', true, false),
      );
      final t = _job('v1_job_failed_job_timeout.json');
      expect(
        (t.error!.code, t.error!.retryable, t.outcomeUnknown),
        ('job_timeout', false, true),
      );
      final e = _job('v1_job_failed_core_error.json');
      expect(
        (e.error!.code, e.error!.retryable, e.outcomeUnknown),
        ('core_error', true, false),
      );
    });

    test('field tak dikenal diabaikan', () {
      final m = _json('v1_job_running.json')..['field_masa_depan'] = {'x': 1};
      expect(Job.fromJson(m).status, JobStatus.running);
    });

    test('status tak dikenal → unknown, polling berhenti', () {
      final m = _json('v1_job_running.json')..['status'] = 'sedang_dipikirkan';
      final j = Job.fromJson(m);
      expect(j.status, JobStatus.unknown);
      expect(j.status.stopsPolling, isTrue);
    });
  });

  group('job tidak valid → invalid_response', () {
    for (final f in [
      'v1_job_invalid_succeeded_no_result.json',
      'v1_job_invalid_awaiting_no_confirmation.json',
      'v1_job_invalid_failed_no_error.json',
      'v1_job_invalid_outcome_unknown_type.json',
      'v1_job_invalid_confirmation_missing_expiry.json',
    ]) {
      test(f, () {
        expect(
          () => _job(f),
          throwsA(
            isA<ApiFailure>().having((e) => e.code, 'code', 'invalid_response'),
          ),
        );
      });
    }
  });

  group('cancel (§4.3, §4.7)', () {
    test('cancel_requested dan cancelled', () {
      expect(
        CancelResult.fromJson(_json('v1_cancel_ok.json')).status,
        JobStatus.cancelRequested,
      );
      expect(
        CancelResult.fromJson(_json('v1_cancel_cancelled.json')).status,
        JobStatus.cancelled,
      );
    });

    test('status hilang → invalid_response', () {
      expect(
        () => CancelResult.fromJson(
          _json('v1_cancel_invalid_missing_status.json'),
        ),
        throwsA(isA<ApiFailure>()),
      );
    });
  });

  group('error §4.6 (body flat → ApiFailure)', () {
    ApiFailure f(String file, int status, {String? retryAfter}) =>
        ApiFailure.fromHttpError(
          status,
          fixture(file),
          retryAfterHeader: retryAfter,
        );

    test('409 idempotency_conflict', () {
      final e = f('v1_error_409_idempotency_conflict.json', 409);
      expect(e.httpStatus, 409);
      expect(e.retryable, isFalse);
      expect(e.safeMessage, 'ID pesan sudah dipakai untuk isi yang berbeda.');
    });

    test('413 payload_too_large', () {
      final e = f('v1_error_413_payload_too_large.json', 413);
      expect((e.code, e.retryable), ('payload_too_large', false));
    });

    test('422 invalid_request', () {
      expect(
        f('v1_error_422_invalid_request.json', 422).code,
        'invalid_request',
      );
    });

    test('429 rate_limited + Retry-After', () {
      final e = f('v1_error_429_rate_limited.json', 429, retryAfter: '7');
      expect((e.code, e.retryable), ('rate_limited', true));
      expect(e.retryAfter, const Duration(seconds: 7));
    });

    test('503 chat_unavailable: tidak retryable, pesan server dipakai', () {
      final e = f('v1_error_503_chat_unavailable.json', 503);
      expect(e.httpStatus, 503);
      expect(e.retryable, isFalse);
      expect(e.safeMessage, 'Chat belum tersedia.');
    });
  });
}
