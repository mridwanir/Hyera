/// Kode pairing HYERA (gateway-v0.1-design.md §5): 8 karakter alfabet
/// Crockford base32, tampil `XXXX-XXXX`.
abstract final class PairingCode {
  static const alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  static const length = 8;
  static const qrPrefix = 'hyera-pair:v1:';

  static final _qrPattern = RegExp(
    r'^hyera-pair:v1:([0-9A-HJKMNP-TV-Z]{4})-?([0-9A-HJKMNP-TV-Z]{4})$',
  );

  /// Normalisasi input manual: huruf besar, buang spasi/strip, dan ganti
  /// karakter yang mirip sesuai aturan Crockford (I/L → 1, O → 0).
  /// Mengembalikan 8 karakter kanonik, atau `null` bila tidak valid.
  static String? normalize(String input) {
    final buffer = StringBuffer();
    for (final rune in input.toUpperCase().runes) {
      var c = String.fromCharCode(rune);
      if (c == ' ' || c == '-' || c == '\t') continue;
      if (c == 'I' || c == 'L') c = '1';
      if (c == 'O') c = '0';
      if (!alphabet.contains(c)) return null;
      buffer.write(c);
    }
    final code = buffer.toString();
    return code.length == length ? code : null;
  }

  /// Membaca isi QR. Hanya teks persis `hyera-pair:v1:<KODE>` yang diterima;
  /// QR lain (mis. URL) ditolak dan tidak pernah dibuka.
  static String? fromQr(String raw) {
    final match = _qrPattern.firstMatch(raw.trim());
    if (match == null) return null;
    return '${match.group(1)}${match.group(2)}';
  }

  /// `ABCD1234` → `ABCD-1234`.
  static String display(String code) => code.length == length
      ? '${code.substring(0, 4)}-${code.substring(4)}'
      : code;
}
