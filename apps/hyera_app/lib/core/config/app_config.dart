/// Implementasi repository yang dipakai aplikasi.
enum RepositoryMode {
  /// Mock in-memory dengan fixture sintetis. Dipakai bila build tidak
  /// memberi `HYERA_API_BASE_URL`. Tanpa jaringan.
  mock,

  /// Gateway HYERA sungguhan lewat HTTPS (`/api/v1`).
  server,
}

/// Konfigurasi build HYERA App.
///
/// Base URL hanya berasal dari `--dart-define=HYERA_API_BASE_URL=...` saat
/// build; tidak pernah di-commit. Tanpa nilai itu aplikasi memakai mock.
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    this.repositoryMode = RepositoryMode.mock,
    this.configError,
  });

  factory AppConfig.fromEnvironment() =>
      AppConfig.parse(const String.fromEnvironment('HYERA_API_BASE_URL'));

  /// Memvalidasi base URL server (APP-G01): wajib `https://` + host, tanpa
  /// kredensial, path, query, atau fragment. Nilai kosong berarti mock.
  factory AppConfig.parse(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return const AppConfig(apiBaseUrl: mockBaseUrl);
    final uri = Uri.tryParse(value);
    String? error;
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      error = 'Base URL server tidak valid.';
    } else if (uri.scheme != 'https') {
      error =
          'Base URL server wajib HTTPS. Koneksi ${uri.scheme}:// ditolak '
          '(APP-G01).';
    } else if (uri.userInfo.isNotEmpty) {
      error = 'Base URL server tidak boleh memuat kredensial.';
    } else if (uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      error = 'Base URL server hanya boleh berisi skema dan host.';
    }
    final origin = uri == null || error != null
        ? ''
        : Uri(
            scheme: 'https',
            host: uri.host,
            port: uri.hasPort ? uri.port : null,
          ).toString();
    return AppConfig(
      apiBaseUrl: origin,
      repositoryMode: RepositoryMode.server,
      configError: error,
    );
  }

  /// Base URL semu untuk mock; tidak pernah dihubungi.
  static const String mockBaseUrl = 'http://localhost';

  /// Versi aplikasi yang ditampilkan di Settings dan dikirim saat pairing.
  static const String appVersion = 'app-v0.2.2';

  final String apiBaseUrl;
  final RepositoryMode repositoryMode;

  /// Alasan konfigurasi ditolak; aplikasi tidak berjalan bila tidak null.
  final String? configError;

  bool get isValid => configError == null;
}
