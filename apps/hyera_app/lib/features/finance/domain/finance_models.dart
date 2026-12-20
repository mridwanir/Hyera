import '../../../core/api/api_failure.dart';
import '../../../core/api/json_reader.dart';
import 'decimal_format.dart';

/// Model baca-saja Finance (gateway-v0.4-design.md §3, §4). Parser ketat:
/// field wajib yang hilang atau bertipe salah menjadi
/// `ApiFailure.invalidResponse`, tidak ada default diam-diam. Semua angka
/// berupa **string desimal**; `null` = tidak tersedia, `"0"` = nol aktual.

enum FinancePeriod {
  thisMonth('this_month', 'Bulan ini'),
  lastMonth('last_month', 'Bulan lalu');

  const FinancePeriod(this.wire, this.label);

  final String wire;
  final String label;
}

/// Uang: [amount] string desimal apa adanya (USD `"50.00"` sudah desimal,
/// bukan satuan minor). [scale] hanya informasi dari server.
final class Money {
  const Money(this.amount, this.currency, this.scale);

  factory Money.fromJson(Object? json) {
    if (json is! Map<String, Object?>) throw ApiFailure.invalidResponse();
    final r = JsonReader(json);
    final amount = r.string('amount');
    if (!isDecimalString(amount)) throw ApiFailure.invalidResponse();
    return Money(amount, r.string('currency'), r.integer('scale'));
  }

  final String amount;
  final String currency;
  final int scale;
}

enum Freshness { fresh, stale, unknown }

enum ReadStatus { ok, empty, partial, error }

class SafeError {
  const SafeError(this.code, this.message);

  final String code;
  final String message;
}

/// Amplop baca umum (§3). [payload] null hanya pada `error`.
class ReadEnvelope<T> {
  const ReadEnvelope({
    required this.schemaVersion,
    required this.generatedAt,
    required this.sourceAsOf,
    required this.freshness,
    required this.status,
    required this.partialReasons,
    required this.safeError,
    required this.revision,
    required this.payload,
  });

  /// [schemaPrefix] mis. `finance.summary`. Major selain `1` ditolak
  /// sebagai `unsupported_contract_version` (keadaan error, bukan crash).
  static ReadEnvelope<T> parse<T>(
    Map<String, Object?> json, {
    required String schemaPrefix,
    required T Function(JsonReader payload) payloadParser,
  }) {
    final r = JsonReader(json)..contractVersion();
    final schema = r.string('schema_version');
    final slash = schema.lastIndexOf('/');
    if (slash < 0 || schema.substring(0, slash) != schemaPrefix) {
      throw ApiFailure.invalidResponse();
    }
    if (schema.substring(slash + 1) != '1') {
      throw ApiFailure.unsupportedContract();
    }
    final status = switch (r.string('status')) {
      'ok' => ReadStatus.ok,
      'empty' => ReadStatus.empty,
      'partial' => ReadStatus.partial,
      'error' => ReadStatus.error,
      _ => throw ApiFailure.invalidResponse(),
    };
    final freshness = switch (json['freshness']) {
      'fresh' => Freshness.fresh,
      'stale' => Freshness.stale,
      _ => Freshness.unknown,
    };
    final sourceRaw = json['source_as_of'];
    final sourceAsOf = <String, DateTime?>{};
    if (sourceRaw is Map<String, Object?>) {
      for (final e in sourceRaw.entries) {
        final v = e.value;
        sourceAsOf[e.key] = v is String ? DateTime.tryParse(v) : null;
      }
    } else if (sourceRaw != null) {
      throw ApiFailure.invalidResponse();
    }
    final reasonsRaw = json['partial_reasons'];
    final reasons = <String>[
      if (reasonsRaw is List<Object?>)
        for (final x in reasonsRaw)
          if (x is String) x,
    ];
    SafeError? safeError;
    final se = r.optionalObject('safe_error');
    if (se != null) {
      safeError = SafeError(se.string('code'), se.string('message'));
    }
    T? payload;
    if (status != ReadStatus.error) {
      payload = payloadParser(r.object('payload'));
    }
    return ReadEnvelope<T>(
      schemaVersion: schema,
      generatedAt: r.dateTime('generated_at'),
      sourceAsOf: sourceAsOf,
      freshness: freshness,
      status: status,
      partialReasons: reasons,
      safeError: safeError,
      // Core mengirim `revision: ""` pada `error` (fixture Core); status
      // lain wajib punya revision.
      revision: status == ReadStatus.error
          ? (r.optionalString('revision') ?? '')
          : r.string('revision'),
      payload: payload,
    );
  }

  final String schemaVersion;
  final DateTime generatedAt;
  final Map<String, DateTime?> sourceAsOf;
  final Freshness freshness;
  final ReadStatus status;
  final List<String> partialReasons;
  final SafeError? safeError;
  final String revision;
  final T? payload;

  bool get isPartial => status == ReadStatus.partial;

  /// `section_failed:<nama>` dari `partial_reasons`.
  bool sectionFailed(String name) =>
      partialReasons.contains('section_failed:$name');

  bool hasReason(String code) => partialReasons.contains(code);
}

// --- Pembantu parser -------------------------------------------------------

Money? _moneyOrNull(JsonReader r, String key) {
  final v = r.json[key];
  return v == null ? null : Money.fromJson(v);
}

Money _money(JsonReader r, String key) => Money.fromJson(r.json[key]);

String _decimal(JsonReader r, String key) {
  final v = r.string(key);
  if (!isDecimalString(v)) throw ApiFailure.invalidResponse();
  return v;
}

String? _decimalOrNull(JsonReader r, String key) {
  final v = r.optionalString(key);
  if (v == null) return null;
  if (!isDecimalString(v)) throw ApiFailure.invalidResponse();
  return v;
}

DateTime? _dateOrNull(JsonReader r, String key) {
  final v = r.optionalString(key);
  return v == null ? null : DateTime.tryParse(v);
}

List<R> _list<R>(JsonReader r, String key, R Function(JsonReader) parse) {
  final v = r.json[key];
  if (v is! List<Object?>) throw ApiFailure.invalidResponse();
  return [
    for (final x in v)
      if (x is Map<String, Object?>)
        parse(JsonReader(x))
      else
        throw ApiFailure.invalidResponse(),
  ];
}

// --- Summary ---------------------------------------------------------------

class CategoryTotal {
  const CategoryTotal(this.name, this.income, this.expense);

  factory CategoryTotal.fromReader(JsonReader r) => CategoryTotal(
    r.string('name'),
    _money(r, 'income'),
    _money(r, 'expense'),
  );

  final String name;
  final Money income;
  final Money expense;
}

class SummaryPayload {
  const SummaryPayload({
    required this.from,
    required this.to,
    required this.income,
    required this.expense,
    required this.net,
    required this.byCategory,
    required this.transactionCount,
  });

  factory SummaryPayload.fromReader(JsonReader r) {
    final period = r.object('period');
    return SummaryPayload(
      from: period.string('from'),
      to: period.string('to'),
      income: _money(r, 'income'),
      expense: _money(r, 'expense'),
      net: _money(r, 'net'),
      byCategory: _list(r, 'by_category', CategoryTotal.fromReader),
      transactionCount: r.integer('transaction_count'),
    );
  }

  final String from;
  final String to;
  final Money income;
  final Money expense;
  final Money net;
  final List<CategoryTotal> byCategory;
  final int transactionCount;
}

// --- Transaksi -------------------------------------------------------------

enum TransactionType { income, expense }

class FinanceTransaction {
  const FinanceTransaction({
    required this.ref,
    required this.date,
    required this.type,
    required this.category,
    required this.account,
    required this.description,
    required this.amount,
  });

  factory FinanceTransaction.fromReader(JsonReader r) => FinanceTransaction(
    ref: r.optionalString('ref'),
    date: r.string('date'),
    type: switch (r.string('type')) {
      'income' => TransactionType.income,
      'expense' => TransactionType.expense,
      _ => throw ApiFailure.invalidResponse(),
    },
    category: r.optionalString('category'),
    account: r.optionalString('account'),
    description: r.optionalString('description'),
    amount: _money(r, 'amount'),
  );

  /// ID internal; tidak ditampilkan dan tidak pernah dicatat. `null` bila
  /// Core menandai `ref_missing`: baris tampil tanpa detail.
  final String? ref;

  /// Tanggal `YYYY-MM-DD` (WIB) apa adanya.
  final String date;
  final TransactionType type;
  final String? category;
  final String? account;
  final String? description;
  final Money amount;
}

class TransactionsPayload {
  const TransactionsPayload({required this.items, required this.nextCursor});

  factory TransactionsPayload.fromReader(JsonReader r) => TransactionsPayload(
    items: _list(r, 'items', FinanceTransaction.fromReader),
    nextCursor: r.optionalString('next_cursor'),
  );

  final List<FinanceTransaction> items;
  final String? nextCursor;
}

// --- Portofolio ------------------------------------------------------------

/// Agregat satu kelompok (saham, kripto, total). Semua `Money?`: `null`
/// berarti tidak tersedia (bukan nol).
class PortfolioTotals {
  const PortfolioTotals({
    this.costActive,
    this.valueNow,
    this.unrealized,
    this.realized,
    this.dividends,
    this.totalReturn,
  });

  factory PortfolioTotals.fromReader(JsonReader r) => PortfolioTotals(
    costActive: _moneyOrNull(r, 'cost_active'),
    valueNow: _moneyOrNull(r, 'value_now'),
    unrealized: _moneyOrNull(r, 'unrealized'),
    realized: _moneyOrNull(r, 'realized'),
    dividends: _moneyOrNull(r, 'dividends'),
    totalReturn: _moneyOrNull(r, 'total_return'),
  );

  final Money? costActive;
  final Money? valueNow;
  final Money? unrealized;
  final Money? realized;
  final Money? dividends;
  final Money? totalReturn;
}

/// Cakupan **total** (tidak ada rincian per kelompok dari server).
class PortfolioCoverage {
  const PortfolioCoverage(this.total, this.valued, this.measured);

  factory PortfolioCoverage.fromReader(JsonReader r) => PortfolioCoverage(
    r.integer('total_positions'),
    r.integer('valued_positions'),
    r.optionalBool('measured'),
  );

  final int total;
  final int valued;

  /// Hanya ada di jawaban Core; `null` bila tidak dikirim.
  final bool? measured;

  /// Sebagian posisi belum ternilai (dari angka server, bukan dihitung dari
  /// daftar posisi).
  bool get isPartial => valued < total;
}

class FxRate {
  const FxRate(this.pair, this.rate, this.asOf);

  factory FxRate.fromReader(JsonReader r) => FxRate(
    r.string('pair'),
    _decimalOrNull(r, 'rate'),
    _dateOrNull(r, 'as_of'),
  );

  final String pair;
  final String? rate;
  final DateTime? asOf;
}

class StockPosition {
  const StockPosition({
    required this.symbol,
    required this.lots,
    this.avgPrice,
    this.price,
    this.value,
    this.pnl,
    this.pnlPct,
    this.priceAsOf,
  });

  factory StockPosition.fromReader(JsonReader r) => StockPosition(
    symbol: r.string('symbol'),
    lots: _decimal(r, 'lots'),
    avgPrice: _moneyOrNull(r, 'avg_price'),
    price: _moneyOrNull(r, 'price'),
    value: _moneyOrNull(r, 'value'),
    pnl: _moneyOrNull(r, 'pnl'),
    pnlPct: _decimalOrNull(r, 'pnl_pct'),
    priceAsOf: _dateOrNull(r, 'price_as_of'),
  );

  final String symbol;
  final String lots;
  final Money? avgPrice;
  final Money? price;
  final Money? value;
  final Money? pnl;
  final String? pnlPct;
  final DateTime? priceAsOf;
}

class CryptoPosition {
  const CryptoPosition({
    required this.symbol,
    required this.quantity,
    this.avgPriceUsd,
    this.priceUsd,
    this.valueIdr,
    this.pnlPct,
    this.priceAsOf,
  });

  factory CryptoPosition.fromReader(JsonReader r) => CryptoPosition(
    symbol: r.string('symbol'),
    quantity: _decimal(r, 'quantity'),
    avgPriceUsd: _moneyOrNull(r, 'avg_price_usd'),
    priceUsd: _moneyOrNull(r, 'price_usd'),
    valueIdr: _moneyOrNull(r, 'value_idr'),
    pnlPct: _decimalOrNull(r, 'pnl_pct'),
    priceAsOf: _dateOrNull(r, 'price_as_of'),
  );

  final String symbol;
  final String quantity;
  final Money? avgPriceUsd;
  final Money? priceUsd;
  final Money? valueIdr;
  final String? pnlPct;
  final DateTime? priceAsOf;

  /// Harga pasar tidak ada: posisi tetap tampil tanpa nilai/hasil.
  bool get priceMissing => priceUsd == null;
}

class DividendEntry {
  const DividendEntry(
    this.date,
    this.symbol,
    this.lots,
    this.perShare,
    this.total,
  );

  factory DividendEntry.fromReader(JsonReader r) => DividendEntry(
    r.string('date'),
    r.string('symbol'),
    _decimal(r, 'lots'),
    _moneyOrNull(r, 'per_share'),
    _moneyOrNull(r, 'total'),
  );

  final String date;
  final String symbol;
  final String lots;
  final Money? perShare;
  final Money? total;
}

class SymbolTotal {
  const SymbolTotal(this.symbol, this.total);

  factory SymbolTotal.fromReader(JsonReader r) =>
      SymbolTotal(r.string('symbol'), _moneyOrNull(r, 'total'));

  final String symbol;
  final Money? total;
}

class DividendsSection {
  const DividendsSection({
    required this.total,
    required this.bySymbol,
    required this.items,
    required this.truncated,
  });

  factory DividendsSection.fromReader(JsonReader r) => DividendsSection(
    total: _moneyOrNull(r, 'total'),
    bySymbol: _list(r, 'by_symbol', SymbolTotal.fromReader),
    items: _list(r, 'items', DividendEntry.fromReader),
    truncated: r.optionalBool('items_truncated') ?? false,
  );

  final Money? total;
  final List<SymbolTotal> bySymbol;
  final List<DividendEntry> items;

  /// Daftar tidak lengkap; total tetap dari server.
  final bool truncated;
}

class RealizedEntry {
  const RealizedEntry(
    this.date,
    this.symbol,
    this.assetType,
    this.quantity,
    this.pnl,
  );

  factory RealizedEntry.fromReader(JsonReader r) => RealizedEntry(
    r.string('date'),
    r.string('symbol'),
    r.optionalString('asset_type'),
    _decimalOrNull(r, 'quantity'),
    _moneyOrNull(r, 'pnl'),
  );

  final String date;
  final String symbol;
  final String? assetType;
  final String? quantity;
  final Money? pnl;
}

class RealizedSection {
  const RealizedSection({
    required this.total,
    required this.items,
    required this.truncated,
  });

  factory RealizedSection.fromReader(JsonReader r) => RealizedSection(
    total: _moneyOrNull(r, 'total'),
    items: _list(r, 'items', RealizedEntry.fromReader),
    truncated: r.optionalBool('items_truncated') ?? false,
  );

  final Money? total;
  final List<RealizedEntry> items;
  final bool truncated;
}

/// `dividends`/`realized` bernilai `null` bila bagiannya gagal
/// (`section_failed:<nama>`).
class PortfolioPayload {
  const PortfolioPayload({
    required this.stocks,
    required this.crypto,
    required this.total,
    required this.coverage,
    required this.fx,
    required this.stockPositions,
    required this.cryptoPositions,
    required this.dividends,
    required this.realized,
  });

  factory PortfolioPayload.fromReader(JsonReader r) {
    final overview = r.object('overview');
    final fxReader = r.optionalObject('fx');
    return PortfolioPayload(
      stocks: PortfolioTotals.fromReader(overview.object('stocks')),
      crypto: PortfolioTotals.fromReader(overview.object('crypto')),
      total: PortfolioTotals.fromReader(overview.object('total')),
      coverage: PortfolioCoverage.fromReader(r.object('coverage')),
      fx: fxReader == null ? null : FxRate.fromReader(fxReader),
      stockPositions: _listOrNull(r, 'stocks', StockPosition.fromReader),
      cryptoPositions: _listOrNull(r, 'crypto', CryptoPosition.fromReader),
      dividends: r.optionalObject('dividends') == null
          ? null
          : DividendsSection.fromReader(r.object('dividends')),
      realized: r.optionalObject('realized') == null
          ? null
          : RealizedSection.fromReader(r.object('realized')),
    );
  }

  final PortfolioTotals stocks;
  final PortfolioTotals crypto;
  final PortfolioTotals total;
  final PortfolioCoverage coverage;
  final FxRate? fx;

  /// `null` bila bagian saham/kripto gagal dimuat.
  final List<StockPosition>? stockPositions;
  final List<CryptoPosition>? cryptoPositions;
  final DividendsSection? dividends;
  final RealizedSection? realized;
}

List<R>? _listOrNull<R>(
  JsonReader r,
  String key,
  R Function(JsonReader) parse,
) => r.json[key] == null ? null : _list(r, key, parse);
