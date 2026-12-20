// app-v0.4.0 F1: model amplop Finance dari fixture gateway dan Core.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/api/api_failure.dart';
import 'package:hyera_app/core/api/json_reader.dart';
import 'package:hyera_app/features/finance/domain/finance_models.dart';

import '../helpers/fake_server_adapter.dart';

Map<String, Object?> _json(String name) =>
    jsonDecode(fixture(name)) as Map<String, Object?>;

ReadEnvelope<SummaryPayload> _summary(Map<String, Object?> j) =>
    ReadEnvelope.parse(
      j,
      schemaPrefix: 'finance.summary',
      payloadParser: SummaryPayload.fromReader,
    );

ReadEnvelope<PortfolioPayload> _portfolio(Map<String, Object?> j) =>
    ReadEnvelope.parse(
      j,
      schemaPrefix: 'finance.portfolio',
      payloadParser: PortfolioPayload.fromReader,
    );

/// Amplop Core sintetis → bentuk yang diterima App dari gateway.
List<(String, Map<String, Object?>)> _core() {
  final list =
      jsonDecode(fixture('core_envelopes_synthetic.json')) as List<Object?>;
  return [
    for (final raw in list.cast<Map<String, Object?>>())
      if (raw['op'] != null)
        (
          raw['op']! as String,
          {
            'api_contract_version': 'v1',
            ...(raw['env']! as Map<String, Object?>),
          },
        ),
  ];
}

void main() {
  group('fixture gateway', () {
    test('summary ok: Money string, net, kategori', () {
      final env = _summary(_json('v1_finance_summary_ok.json'));
      expect(env.status, ReadStatus.ok);
      expect(env.freshness, Freshness.fresh);
      expect(env.revision, 'rev-summary-0001');
      final p = env.payload!;
      expect(p.income.amount, '7391846520');
      expect(p.income.currency, 'IDR');
      expect(p.net.amount, '7389696520');
      expect(p.byCategory, hasLength(2));
      expect(p.byCategory.last.expense.amount, '2150000');
      expect(p.byCategory.first.expense.amount, '0');
      expect(p.transactionCount, 12);
    });

    test('portofolio partial: null ≠ "0", coverage total, bagian valid', () {
      final env = _portfolio(_json('v1_finance_portfolio_partial.json'));
      expect(env.status, ReadStatus.partial);
      expect(env.partialReasons, ['price_missing']);
      expect(env.freshness, Freshness.stale);
      final p = env.payload!;
      expect(p.crypto.valueNow, isNull);
      expect(p.crypto.totalReturn, isNull);
      expect(p.crypto.realized!.amount, '0'); // nol aktual, bukan null
      expect(p.coverage.total, 3);
      expect(p.coverage.valued, 2);
      expect(p.coverage.isPartial, isTrue);
      expect(p.coverage.measured, isNull); // hanya dikirim Core
      expect(p.cryptoPositions!.single.priceMissing, isTrue);
      expect(p.cryptoPositions!.single.quantity, '0.12345678');
      expect(p.cryptoPositions!.single.valueIdr, isNull);
      expect(p.stockPositions!.single.pnlPct, '10.00');
      expect(p.fx!.rate, '16000');
      expect(env.sourceAsOf['cashflow'], isNull);
      expect(env.sourceAsOf['prices'], DateTime.utc(2026, 12, 19, 9));
    });

    test('transaksi: halaman, kosong, detail', () {
      final page = ReadEnvelope.parse(
        _json('v1_finance_transactions_page.json'),
        schemaPrefix: 'finance.transactions',
        payloadParser: TransactionsPayload.fromReader,
      );
      expect(page.payload!.items, hasLength(2));
      expect(page.payload!.nextCursor, 'eyJ2IjoxfQ');
      expect(page.payload!.items.first.type, TransactionType.expense);
      final empty = ReadEnvelope.parse(
        _json('v1_finance_transactions_empty.json'),
        schemaPrefix: 'finance.transactions',
        payloadParser: TransactionsPayload.fromReader,
      );
      expect(empty.status, ReadStatus.empty);
      expect(empty.payload!.items, isEmpty);
      expect(empty.payload!.nextCursor, isNull);
      final one = ReadEnvelope.parse(
        _json('v1_finance_transaction_ok.json'),
        schemaPrefix: 'finance.transaction',
        payloadParser: FinanceTransaction.fromReader,
      );
      expect(one.payload!.description, 'DEMO makan siang');
    });
  });

  group('amplop Core sintetis (48 kasus)', () {
    test('semua terurai tanpa pengecualian, error membawa safe_error', () {
      var parsed = 0;
      for (final (op, original) in _core()) {
        var json = original;
        final prefix = op;
        final isTx = op == 'finance.transactions';
        if (isTx && json['payload'] is Map<String, Object?>) {
          // Gateway mengganti next_offset → next_cursor.
          final payload = Map<String, Object?>.of(
            json['payload'] as Map<String, Object?>,
          );
          payload['next_cursor'] = payload.remove('next_offset') == null
              ? null
              : 'c';
          json = {...json, 'payload': payload};
        }
        final env = switch (op) {
          'finance.summary' => ReadEnvelope.parse(
            json,
            schemaPrefix: prefix,
            payloadParser: SummaryPayload.fromReader,
          ),
          'finance.transactions' => ReadEnvelope.parse(
            json,
            schemaPrefix: prefix,
            payloadParser: TransactionsPayload.fromReader,
          ),
          'finance.transaction' => ReadEnvelope.parse(
            json,
            schemaPrefix: prefix,
            payloadParser: FinanceTransaction.fromReader,
          ),
          _ => ReadEnvelope.parse(
            json,
            schemaPrefix: prefix,
            payloadParser: PortfolioPayload.fromReader,
          ),
        };
        parsed++;
        if (env.status == ReadStatus.error) {
          expect(env.payload, isNull);
          expect(env.safeError, isNotNull);
        } else {
          expect(env.payload, isNotNull);
        }
      }
      expect(parsed, greaterThanOrEqualTo(40));
    });

    test('section_failed: bagian null, bagian lain tetap ada', () {
      final env = _core()
          .map((e) => e.$2)
          .where(
            (j) => (j['partial_reasons'] as List).contains(
              'section_failed:dividends',
            ),
          )
          .map(_portfolio)
          .single;
      expect(env.sectionFailed('dividends'), isTrue);
      expect(env.sectionFailed('realized'), isTrue);
      expect(env.payload!.dividends, isNull);
      expect(env.payload!.realized, isNull);
      expect(env.payload!.stockPositions, isNotEmpty);
    });

    test('fx_missing: kurs null, nilai kripto tidak dikarang', () {
      final env = _core()
          .map((e) => e.$2)
          .where((j) => (j['partial_reasons'] as List).contains('fx_missing'))
          .map(_portfolio)
          .single;
      expect(env.payload!.fx!.rate, isNull);
      expect(env.payload!.total.costActive, isNull);
    });

    test('ref_missing: baris tanpa ref tetap terurai', () {
      final j = _core()
          .where((e) => e.$1 == 'finance.transactions')
          .map((e) => e.$2)
          .firstWhere(
            (j) => (j['partial_reasons'] as List).contains('ref_missing'),
          );
      final payload = Map<String, Object?>.of(
        j['payload'] as Map<String, Object?>,
      );
      payload['next_cursor'] = null;
      final env = ReadEnvelope.parse(
        {...j, 'payload': payload},
        schemaPrefix: 'finance.transactions',
        payloadParser: TransactionsPayload.fromReader,
      );
      expect(env.payload!.items.single.ref, isNull);
    });

    test('kode partial_reasons tak dikenal tidak membuat gagal', () {
      final j = _json('v1_finance_summary_ok.json');
      j['status'] = 'partial';
      j['partial_reasons'] = ['kode_masa_depan', 'rows_skipped'];
      final env = _summary(j);
      expect(env.isPartial, isTrue);
      expect(env.hasReason('rows_skipped'), isTrue);
    });
  });

  group('penolakan', () {
    test('major schema_version tak dikenal → unsupported contract', () {
      final j = _json('v1_finance_summary_ok.json')
        ..['schema_version'] = 'finance.summary/2';
      expect(
        () => _summary(j),
        throwsA(
          isA<ApiFailure>().having(
            (f) => f.code,
            'code',
            ApiErrorCode.unsupportedContractVersion,
          ),
        ),
      );
    });

    test('schema untuk op lain ditolak', () {
      final j = _json('v1_finance_summary_ok.json')
        ..['schema_version'] = 'finance.portfolio/1';
      expect(() => _summary(j), throwsA(isA<ApiFailure>()));
    });

    test('versi kontrak API tak dikenal ditolak', () {
      final j = _json('v1_finance_summary_ok.json')
        ..['api_contract_version'] = 'v9';
      expect(() => _summary(j), throwsA(isA<ApiFailure>()));
    });

    test('Money dengan amount bukan desimal / tipe angka ditolak', () {
      for (final bad in ['12,5', '1e3', 'abc', '']) {
        final j = _json('v1_finance_summary_ok.json');
        (j['payload'] as Map<String, Object?>)['income'] = {
          'amount': bad,
          'currency': 'IDR',
          'scale': 0,
        };
        expect(() => _summary(j), throwsA(isA<ApiFailure>()), reason: bad);
      }
      final j = _json('v1_finance_summary_ok.json');
      (j['payload'] as Map<String, Object?>)['income'] = {
        'amount': 1000, // angka JSON, bukan string
        'currency': 'IDR',
        'scale': 0,
      };
      expect(() => _summary(j), throwsA(isA<ApiFailure>()));
    });

    test('field wajib hilang → invalid_response, bukan nilai bawaan', () {
      final j = _json('v1_finance_summary_ok.json');
      (j['payload'] as Map<String, Object?>).remove('net');
      expect(() => _summary(j), throwsA(isA<ApiFailure>()));
    });

    test('status tak dikenal ditolak', () {
      final j = _json('v1_finance_summary_ok.json')..['status'] = 'mungkin';
      expect(() => _summary(j), throwsA(isA<ApiFailure>()));
    });

    test('freshness tak dikenal dibaca sebagai unknown', () {
      final j = _json('v1_finance_summary_ok.json')..['freshness'] = 'basi?';
      expect(_summary(j).freshness, Freshness.unknown);
    });
  });

  test('JsonReader dipakai ketat (sanity)', () {
    expect(
      () => JsonReader(<String, Object?>{}).string('x'),
      throwsA(isA<ApiFailure>()),
    );
  });
}
