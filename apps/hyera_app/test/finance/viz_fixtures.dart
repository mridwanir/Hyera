// Fixture sintetis untuk visual app-v0.4.2 (V3/V4/V6). Tanpa fixture gateway
// baru: JSON dibangun dari fixture yang ada.
import 'package:hyera_app/features/finance/domain/finance_models.dart';

import 'fake_finance_repository.dart';

Map<String, Object?> money(String amount) => {
  'amount': amount,
  'currency': 'IDR',
  'scale': 0,
};

/// Portofolio status `ok` (semua posisi ternilai) dengan nilai yang bisa diatur.
/// [crypto]/[total] `null` → `value_now` null (tidak tersedia).
Map<String, Object?> okPortfolioJson({
  String? stocks = '11000000',
  String? crypto = '3000000',
  String? total = '14000000',
  String status = 'ok',
  int totalPositions = 3,
  int valuedPositions = 3,
  List<String?> stockPcts = const ['10.00', '-5.00'],
  List<String?> cryptoPcts = const ['-20.00', '13.33'],
}) {
  final j = jsonFixture('v1_finance_portfolio_partial.json');
  j['status'] = status;
  j['freshness'] = 'fresh';
  j['partial_reasons'] = status == 'ok' ? <String>[] : ['price_missing'];
  final payload = Map<String, Object?>.from(j['payload']! as Map);
  final overview = Map<String, Object?>.from(payload['overview']! as Map);
  Map<String, Object?> group(String name, String? v) {
    final g = Map<String, Object?>.from(overview[name]! as Map);
    g['value_now'] = v == null ? null : money(v);
    return g;
  }

  overview['stocks'] = group('stocks', stocks);
  overview['crypto'] = group('crypto', crypto);
  overview['total'] = group('total', total);
  payload['overview'] = overview;
  payload['coverage'] = {
    'total_positions': totalPositions,
    'valued_positions': valuedPositions,
  };
  payload['stocks'] = [
    for (var i = 0; i < stockPcts.length; i++)
      {
        'symbol': 'DEMO-S${i + 1}',
        'lots': '10',
        'avg_price': money('1000'),
        'price': money('1100'),
        'value': money('11000000'),
        'pnl': money('1000000'),
        'pnl_pct': stockPcts[i],
        'price_as_of': '2026-12-19T09:00:00Z',
      },
  ];
  payload['crypto'] = [
    for (var i = 0; i < cryptoPcts.length; i++)
      {
        'symbol': 'DEMO-C${i + 1}',
        'quantity': '0.5',
        'avg_price_usd': {'amount': '100', 'currency': 'USD', 'scale': 2},
        'price_usd': {'amount': '120', 'currency': 'USD', 'scale': 2},
        'value_idr': money('3000000'),
        'pnl_pct': cryptoPcts[i],
        'price_as_of': '2026-12-19T09:00:00Z',
      },
  ];
  j['payload'] = payload;
  return j;
}

ReadEnvelope<PortfolioPayload> okPortfolio({
  String? stocks = '11000000',
  String? crypto = '3000000',
  String? total = '14000000',
  String status = 'ok',
  int totalPositions = 3,
  int valuedPositions = 3,
  List<String?> stockPcts = const ['10.00', '-5.00'],
  List<String?> cryptoPcts = const ['-20.00', '13.33'],
}) => portfolioEnvelope(
  okPortfolioJson(
    stocks: stocks,
    crypto: crypto,
    total: total,
    status: status,
    totalPositions: totalPositions,
    valuedPositions: valuedPositions,
    stockPcts: stockPcts,
    cryptoPcts: cryptoPcts,
  ),
);

FakeFinanceRepository portfolioRepo(ReadEnvelope<PortfolioPayload> env) =>
    FakeFinanceRepository(
      onSummary: (_, _) async => summaryEnvelope(),
      onTransactions: (_, _, _) async => transactionsEnvelope(),
      onTransaction: (_) async => transactionEnvelope(),
      onPortfolio: (_) async => env,
    );
