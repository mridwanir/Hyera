import 'dart:convert';

import '../../../core/api/api_failure.dart';
import '../domain/finance_models.dart';
import 'finance_repository.dart';

/// Fixture sintetis Mode contoh (finance-portfolio-extension.md §9). Disiapkan
/// dan tidak dihitung saat runtime. Hanya dipakai bila Mode contoh menyala;
/// **bukan** cadangan saat server gagal.
class SampleFinanceRepository implements FinanceRepository {
  SampleFinanceRepository();

  static const _head =
      '"api_contract_version":"v1","generated_at":"2026-12-19T10:00:00Z",'
      '"freshness":"fresh","safe_error":null';

  static String _m(String amount, [String currency = 'IDR', int scale = 0]) =>
      '{"amount":"$amount","currency":"$currency","scale":$scale}';

  static final _tx1 =
      '{"ref":"sample-tx-1","date":"2026-12-18","type":"expense",'
      '"category":"Belanja","account":"Dompet Contoh",'
      '"description":"Belanja Contoh","amount":${_m('111000')}}';
  static final _tx2 =
      '{"ref":"sample-tx-2","date":"2026-12-17","type":"income",'
      '"category":"Gaji","account":"Bank Contoh",'
      '"description":"Gaji Contoh","amount":${_m('5555000')}}';

  @override
  Future<ReadEnvelope<SummaryPayload>> summary(
    FinancePeriod period, {
    bool noCache = false,
  }) async => ReadEnvelope.parse(
    _json(
      '{$_head,"schema_version":"finance.summary/1","status":"ok",'
      '"source_as_of":{"cashflow":"2026-12-19T09:59:00Z"},'
      '"partial_reasons":[],"revision":"sample-summary",'
      '"payload":{"period":{"from":"2026-12-01","to":"2026-12-31"},'
      '"income":${_m('5555000')},"expense":${_m('2222000')},'
      '"net":${_m('3333000')},"by_category":['
      '{"name":"Gaji","income":${_m('5555000')},"expense":${_m('0')}},'
      '{"name":"Belanja","income":${_m('0')},"expense":${_m('2222000')}}],'
      '"transaction_count":2}}',
    ),
    schemaPrefix: 'finance.summary',
    payloadParser: SummaryPayload.fromReader,
  );

  @override
  Future<ReadEnvelope<TransactionsPayload>> transactions(
    FinancePeriod period, {
    String? cursor,
    int limit = 30,
    bool noCache = false,
  }) async => ReadEnvelope.parse(
    _json(
      '{$_head,"schema_version":"finance.transactions/1","status":"ok",'
      '"source_as_of":{"cashflow":"2026-12-19T09:59:00Z"},'
      '"partial_reasons":[],"revision":"sample-tx",'
      '"payload":{"items":[$_tx1,$_tx2],"next_cursor":null}}',
    ),
    schemaPrefix: 'finance.transactions',
    payloadParser: TransactionsPayload.fromReader,
  );

  @override
  Future<ReadEnvelope<FinanceTransaction>> transaction(String ref) async {
    final body = ref == 'sample-tx-2' ? _tx2 : _tx1;
    return ReadEnvelope.parse(
      _json(
        '{$_head,"schema_version":"finance.transaction/1","status":"ok",'
        '"source_as_of":{"cashflow":"2026-12-19T09:59:00Z"},'
        '"partial_reasons":[],"revision":"sample-tx-detail","payload":$body}',
      ),
      schemaPrefix: 'finance.transaction',
      payloadParser: FinanceTransaction.fromReader,
    );
  }

  @override
  Future<ReadEnvelope<PortfolioPayload>> portfolio({
    bool noCache = false,
  }) async => ReadEnvelope.parse(
    _json(
      '{$_head,"schema_version":"finance.portfolio/1","status":"partial",'
      '"source_as_of":{"cashflow":null,"prices":"2026-12-19T09:00:00Z",'
      '"fx":"2026-12-18T09:00:00Z"},'
      '"partial_reasons":["price_missing"],"revision":"sample-pf",'
      '"payload":{"overview":{'
      '"stocks":{"cost_active":${_m('9000000')},"value_now":${_m('8400000')},'
      '"unrealized":${_m('-600000')},"realized":${_m('300000')},'
      '"dividends":${_m('100000')},"total_return":${_m('-200000')}},'
      '"crypto":{"cost_active":${_m('3000000')},"value_now":${_m('3400000')},'
      '"unrealized":${_m('400000')},"realized":${_m('0')},'
      '"dividends":${_m('0')},"total_return":${_m('400000')}},'
      '"total":{"cost_active":${_m('12000000')},"value_now":${_m('11800000')},'
      '"unrealized":${_m('-200000')},"realized":${_m('300000')},'
      '"dividends":${_m('100000')},"total_return":${_m('200000')}}},'
      '"coverage":{"total_positions":4,"valued_positions":3,"measured":true},'
      '"fx":{"pair":"USD/IDR","rate":"16000","as_of":"2026-12-18T09:00:00Z"},'
      '"stocks":['
      '{"symbol":"DEMO-A","lots":"40","avg_price":${_m('2000')},'
      '"price":${_m('1900')},"value":${_m('7600000')},"pnl":${_m('-400000')},'
      '"pnl_pct":"-5.00","price_as_of":"2026-12-19T09:00:00Z"},'
      '{"symbol":"DEMO-B","lots":"10","avg_price":${_m('1000')},'
      '"price":${_m('800')},"value":${_m('800000')},"pnl":${_m('-200000')},'
      '"pnl_pct":"-20.00","price_as_of":"2026-12-19T09:00:00Z"}],'
      '"crypto":['
      '{"symbol":"DEMO-C","quantity":"0.05000000",'
      '"avg_price_usd":${_m('3750.00', 'USD', 2)},'
      '"price_usd":${_m('4250.00', 'USD', 2)},"value_idr":${_m('3400000')},'
      '"pnl_pct":"13.33","price_as_of":"2026-12-19T09:00:00Z"},'
      '{"symbol":"DEMO-D","quantity":"0.12500000","avg_price_usd":null,'
      '"price_usd":null,"value_idr":null,"pnl_pct":null,"price_as_of":null}],'
      '"dividends":{"total":${_m('100000')},"by_symbol":['
      '{"symbol":"DEMO-A","total":${_m('100000')}}],"items":['
      '{"date":"2026-12-10","symbol":"DEMO-A","lots":"40",'
      '"per_share":${_m('25')},"total":${_m('100000')}}],'
      '"items_total":1,"items_truncated":false},'
      '"realized":{"total":${_m('300000')},"items":['
      '{"date":"2026-12-08","symbol":"DEMO-E","asset_type":"stock",'
      '"quantity":"5","pnl":${_m('300000')}}],'
      '"items_total":1,"items_truncated":false}}}',
    ),
    schemaPrefix: 'finance.portfolio',
    payloadParser: PortfolioPayload.fromReader,
  );

  static Map<String, Object?> _json(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw ApiFailure.invalidResponse();
    }
    return decoded;
  }
}
