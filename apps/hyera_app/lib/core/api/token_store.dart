import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Antarmuka penyimpanan token. Di app-v0.1.2 **belum dipakai**: belum ada
/// enrollment/auth (app-v0.1.3, ADR-APP-002). Tidak ada token yang ditulis.
abstract interface class TokenStore {
  Future<String?> readAccessToken();
  Future<void> writeAccessToken(String token);
  Future<void> clear();
}

/// Implementasi berbasis Flutter Secure Storage (Android Keystore).
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accessTokenKey = 'hyera_access_token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readAccessToken() => _storage.read(key: _accessTokenKey);

  @override
  Future<void> writeAccessToken(String token) =>
      _storage.write(key: _accessTokenKey, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _accessTokenKey);
}
