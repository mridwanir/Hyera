import 'dart:convert';

import 'package:hyera_app/features/finance/data/finance_repository.dart';
import 'package:hyera_app/features/finance/domain/finance_models.dart';

import '../helpers/fake_server_adapter.dart';

Map<String, Object?> jsonFixture(String name) =>
    jsonDecode(fixture(name)) as Map<String, Object?>;

ReadEnvelope<SummaryPayload> summaryEnvelope([Map<String, Object?>? j]) =>
    ReadEnvelope.parse(
      j ?? jsonFixture('v1_finance_summary_ok.json'),
      schemaPrefix: 'finance.summary',
      payloadParser: SummaryPayload.fromReader,
    );

ReadEnvelope<TransactionsPayload> transactionsEnvelope([
  Map<String, Object?>? j,
]) => ReadEnvelope.parse(
  j ?? jsonFixture('v1_finance_transactions_page.json'),
  schemaPrefix: 'finance.transactions',
  payloadParser: TransactionsPayload.fromReader,
);

ReadEnvelope<FinanceTransaction> transactionEnvelope([
  Map<String, Object?>? j,
]) => ReadEnvelope.parse(
  j ?? jsonFixture('v1_finance_transaction_ok.json'),
  schemaPrefix: 'finance.transaction',
  payloadParser: FinanceTransaction.fromReader,
);

ReadEnvelope<PortfolioPayload> portfolioEnvelope([Map<String, Object?>? j]) =>
    ReadEnvelope.parse(
      j ?? jsonFixture('v1_finance_portfolio_partial.json'),
      schemaPrefix: 'finance.portfolio',
      payloadParser: PortfolioPayload.fromReader,
    );

/// Repository palsu: tiap panggilan dicatat dan dijawab lewat closure.
class FakeFinanceRepository implements FinanceRepository {
  FakeFinanceRepository({
    this.onSummary,
    this.onTransactions,
    this.onTransaction,
    this.onPortfolio,
  });

  Future<ReadEnvelope<SummaryPayload>> Function(
    FinancePeriod period,
    bool noCache,
  )?
  onSummary;
  Future<ReadEnvelope<TransactionsPayload>> Function(
    FinancePeriod period,
    String? cursor,
    bool noCache,
  )?
  onTransactions;
  Future<ReadEnvelope<FinanceTransaction>> Function(String ref)? onTransaction;
  Future<ReadEnvelope<PortfolioPayload>> Function(bool noCache)? onPortfolio;

  final calls = <String>[];

  @override
  Future<ReadEnvelope<SummaryPayload>> summary(
    FinancePeriod period, {
    bool noCache = false,
  }) {
    calls.add('summary:${period.wire}:${noCache ? 'nc' : 'c'}');
    return onSummary!(period, noCache);
  }

  @override
  Future<ReadEnvelope<TransactionsPayload>> transactions(
    FinancePeriod period, {
    String? cursor,
    int limit = 30,
    bool noCache = false,
  }) {
    calls.add('tx:${period.wire}:${cursor ?? '-'}:${noCache ? 'nc' : 'c'}');
    return onTransactions!(period, cursor, noCache);
  }

  @override
  Future<ReadEnvelope<FinanceTransaction>> transaction(String ref) {
    calls.add('tx1');
    return onTransaction!(ref);
  }

  @override
  Future<ReadEnvelope<PortfolioPayload>> portfolio({bool noCache = false}) {
    calls.add('pf:${noCache ? 'nc' : 'c'}');
    return onPortfolio!(noCache);
  }
}

/// Halaman transaksi sintetis dengan [refs] dan kursor [next].
Map<String, Object?> txPage(
  String generatedAt,
  List<String> refs,
  String? next, {
  String? status,
}) {
  final j = jsonFixture('v1_finance_transactions_page.json');
  final payload = Map<String, Object?>.of(
    j['payload']! as Map<String, Object?>,
  );
  final template =
      (payload['items']! as List<Object?>).first! as Map<String, Object?>;
  payload['items'] = [
    for (final r in refs) {...template, 'ref': r},
  ];
  payload['next_cursor'] = next;
  return {
    ...j,
    'generated_at': generatedAt,
    'status': ?status,
    'payload': payload,
  };
}
