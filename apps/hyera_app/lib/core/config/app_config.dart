/// Konfigurasi build HYERA App.
///
/// Nilai hanya berasal dari `--dart-define` saat build. Tidak ada URL
/// produksi, token, atau credential di source code.
class AppConfig {
  const AppConfig({required this.apiBaseUrl});

  /// Membaca konfigurasi dari `--dart-define=HYERA_API_BASE_URL=...`.
  /// Default `http://localhost` hanya untuk mock lokal.
  factory AppConfig.fromEnvironment() => const AppConfig(
    apiBaseUrl: String.fromEnvironment(
      'HYERA_API_BASE_URL',
      defaultValue: defaultApiBaseUrl,
    ),
  );

  static const String defaultApiBaseUrl = 'http://localhost';

  final String apiBaseUrl;

  /// `true` bila base URL masih default mock (belum ada backend sungguhan).
  bool get isMockDefault => apiBaseUrl == defaultApiBaseUrl;
}
