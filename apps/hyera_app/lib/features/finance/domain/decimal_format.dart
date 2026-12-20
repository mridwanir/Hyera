/// Format tampilan angka Finance dari **string desimal**, tanpa `double`,
/// `num`, atau `NumberFormat`. App tidak menghitung: fungsi di sini hanya
/// mengelompokkan digit (`.` ribuan, `,` desimal) dan menentukan tanda dari
/// teksnya. Nol aktual (`"0"`) berbeda dari tidak tersedia (`null`); `null`
/// ditangani pemanggil dan tidak pernah diubah menjadi nol di sini.
library;

final _decimalPattern = RegExp(r'^-?\d+(\.\d+)?$');

/// `true` bila [s] string desimal sederhana (`-12`, `0.05000000`).
bool isDecimalString(String s) => _decimalPattern.hasMatch(s);

/// Tanda minus tipografis untuk nilai negatif.
const minusSign = '\u2212';

/// Hasil urai string desimal. Tidak ada konversi ke bilangan.
final class DecimalText {
  const DecimalText._(this.negative, this.integer, this.fraction);

  /// `null` bila [source] bukan string desimal.
  static DecimalText? tryParse(String source) {
    if (!isDecimalString(source)) return null;
    final negative = source.startsWith('-');
    final body = negative ? source.substring(1) : source;
    final dot = body.indexOf('.');
    var integer = dot < 0 ? body : body.substring(0, dot);
    final fraction = dot < 0 ? null : body.substring(dot + 1);
    integer = integer.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    return DecimalText._(negative, integer, fraction);
  }

  final bool negative;
  final String integer;
  final String? fraction;

  /// Nol aktual (`0`, `0.00`, `-0`).
  bool get isZero =>
      !integer.contains(RegExp('[1-9]')) &&
      (fraction == null || !fraction!.contains(RegExp('[1-9]')));

  /// Negatif sungguhan (`-0` bukan negatif).
  bool get isNegative => negative && !isZero;

  bool get isPositive => !negative && !isZero;

  /// Nilai mutlak berpemisah: `1.234,50`. Presisi desimal tidak dikurangi.
  String get absolute {
    final grouped = _group(integer);
    return fraction == null ? grouped : '$grouped,$fraction';
  }
}

String _group(String digits) {
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write('.');
    b.write(digits[i]);
  }
  return b.toString();
}

/// `-1234.50` → `−1.234,50`. String yang bukan desimal dikembalikan apa
/// adanya (model sudah menolaknya; ini hanya pengaman).
String formatDecimal(String source) {
  final d = DecimalText.tryParse(source);
  if (d == null) return source;
  return d.isNegative ? '$minusSign${d.absolute}' : d.absolute;
}

/// Tanda tampilan untuk untung/rugi: `+` bila positif, `−` bila negatif,
/// kosong bila nol.
String signOf(DecimalText d) => d.isPositive
    ? '+'
    : d.isNegative
    ? minusSign
    : '';

/// Awalan mata uang. IDR `Rp`, lainnya kode apa adanya (`USD`).
String currencyPrefix(String currency) => currency == 'IDR' ? 'Rp' : currency;

/// `Rp 1.234`, `USD 50,00`; negatif `−Rp 1.234`. [showPlus] menambah `+`
/// pada nilai positif (untung).
String formatAmount(String amount, String currency, {bool showPlus = false}) {
  final d = DecimalText.tryParse(amount);
  final prefix = currencyPrefix(currency);
  if (d == null) return '$prefix $amount';
  final sign = d.isNegative ? minusSign : (showPlus && d.isPositive ? '+' : '');
  return '$sign$prefix ${d.absolute}';
}

/// `5.00` → `5,00%`; [showSign] menambah `+`/`−`.
String formatPercent(String percent, {bool showSign = false}) {
  final d = DecimalText.tryParse(percent);
  if (d == null) return '$percent%';
  final sign = showSign ? signOf(d) : (d.isNegative ? minusSign : '');
  return '$sign${d.absolute}%';
}

/// Penanda placeholder tersamar (panjang tetap, tidak mengikuti nilai).
abstract final class Masked {
  static const idr = 'Rp ••••';
  static const usd = 'USD ••••';
  static const percent = '••%';
  static const lot = '•••• lot';
  static const coin = '•••• koin';
  static const quantity = '••••';

  static String money(String currency) => currency == 'IDR' ? idr : usd;
}
