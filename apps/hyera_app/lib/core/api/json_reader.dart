import 'api_failure.dart';

/// Versi kontrak API yang dipahami client ini.
const supportedApiContractVersions = {'v1'};

/// Pembaca JSON ketat untuk model kontrak. Setiap field hilang atau bertipe
/// salah melempar [ApiFailure.invalidResponse]; tidak ada nilai default diam
/// diam (mis. menganggap field hilang sebagai 0 atau kosong).
extension type JsonReader(Map<String, Object?> json) {
  /// Memastikan `api_contract_version` ada dan dikenal.
  String contractVersion() {
    final v = json['api_contract_version'];
    if (v is! String) throw ApiFailure.invalidResponse();
    if (!supportedApiContractVersions.contains(v)) {
      throw ApiFailure.unsupportedContract();
    }
    return v;
  }

  String string(String key) {
    final v = json[key];
    if (v is String && v.isNotEmpty) return v;
    throw ApiFailure.invalidResponse();
  }

  String? optionalString(String key) {
    final v = json[key];
    if (v == null || v is String) return v as String?;
    throw ApiFailure.invalidResponse();
  }

  /// Waktu ISO 8601 (mis. `2026-12-04T10:00:00Z`).
  DateTime dateTime(String key) {
    final parsed = DateTime.tryParse(string(key));
    if (parsed == null) throw ApiFailure.invalidResponse();
    return parsed;
  }

  bool boolean(String key) {
    final v = json[key];
    if (v is bool) return v;
    throw ApiFailure.invalidResponse();
  }

  /// Bilangan bulat wajib.
  int integer(String key) {
    final v = json[key];
    if (v is int) return v;
    throw ApiFailure.invalidResponse();
  }

  bool? optionalBool(String key) {
    final v = json[key];
    if (v == null || v is bool) return v as bool?;
    throw ApiFailure.invalidResponse();
  }

  int? optionalInt(String key) {
    final v = json[key];
    if (v == null || v is int) return v as int?;
    throw ApiFailure.invalidResponse();
  }

  JsonReader object(String key) {
    final v = json[key];
    if (v is Map<String, Object?>) return JsonReader(v);
    throw ApiFailure.invalidResponse();
  }

  JsonReader? optionalObject(String key) {
    final v = json[key];
    if (v == null) return null;
    if (v is Map<String, Object?>) return JsonReader(v);
    throw ApiFailure.invalidResponse();
  }
}
