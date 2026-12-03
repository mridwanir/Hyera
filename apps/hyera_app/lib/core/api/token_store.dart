import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Penyimpanan token sesi perangkat (ADR-APP-002, gateway §5). Token tidak
/// pernah dicetak, di-log, atau ditampilkan.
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

/// Penyimpanan in-memory untuk mode mock: token demo tidak pernah ditulis
/// ke Keystore, dan hilang saat aplikasi ditutup.
class InMemoryTokenStore implements TokenStore {
  String? _token;

  @override
  Future<String?> readAccessToken() async => _token;

  @override
  Future<void> writeAccessToken(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}
