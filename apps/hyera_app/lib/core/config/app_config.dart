/// Implementasi repository yang dipakai aplikasi.
enum RepositoryMode {
  /// Mock in-memory dengan fixture sintetis (default app-v0.1.x).
  mock,

  /// HTTP `/api/v1`. Belum ada gateway sampai app-v0.1.3+.
  http,
}

/// Konfigurasi build HYERA App.
///
/// Nilai hanya berasal dari `--dart-define` saat build. Tidak ada URL
/// produksi, token, atau credential di source code.
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    this.repositoryMode = RepositoryMode.mock,
  });

  /// Membaca `--dart-define=HYERA_API_BASE_URL=...` dan
  /// `--dart-define=HYERA_REPOSITORY=mock|http`.
  /// Default `http://localhost` + mock: tidak ada jaringan sungguhan.
  factory AppConfig.fromEnvironment() => const AppConfig(
    apiBaseUrl: String.fromEnvironment(
      'HYERA_API_BASE_URL',
      defaultValue: defaultApiBaseUrl,
    ),
    repositoryMode: String.fromEnvironment('HYERA_REPOSITORY') == 'http'
        ? RepositoryMode.http
        : RepositoryMode.mock,
  );

  static const String defaultApiBaseUrl = 'http://localhost';

  /// Versi aplikasi yang ditampilkan di Settings.
  static const String appVersion = 'app-v0.1.2';

  final String apiBaseUrl;
  final RepositoryMode repositoryMode;

  /// `true` bila base URL masih default mock (belum ada backend sungguhan).
  bool get isMockDefault => apiBaseUrl == defaultApiBaseUrl;
}
