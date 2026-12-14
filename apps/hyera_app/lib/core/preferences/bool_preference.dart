import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../backend/repository_providers.dart';
import '../config/app_config.dart';

/// Sakelar tampilan yang disimpan di HP seperti tema. Bukan data pribadi;
/// kuncinya terpisah dari token sehingga tetap ada setelah Keluar.
abstract interface class BoolPreferenceStore {
  Future<bool?> read(String key);
  Future<void> write(String key, bool value);
}

class SecureBoolPreferenceStore implements BoolPreferenceStore {
  SecureBoolPreferenceStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<bool?> read(String key) async =>
      switch (await _storage.read(key: key)) {
        'true' => true,
        'false' => false,
        _ => null,
      };

  @override
  Future<void> write(String key, bool value) =>
      _storage.write(key: key, value: '$value');
}

/// Mode mock/test: tidak ditulis ke Keystore.
class InMemoryBoolPreferenceStore implements BoolPreferenceStore {
  InMemoryBoolPreferenceStore([Map<String, bool>? initial])
    : _values = {...?initial};

  final Map<String, bool> _values;

  @override
  Future<bool?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, bool value) async => _values[key] = value;
}

final boolPreferenceStoreProvider = Provider<BoolPreferenceStore>((ref) {
  final config = ref.watch(appConfigProvider);
  return config.isValid && config.repositoryMode == RepositoryMode.server
      ? SecureBoolPreferenceStore()
      : InMemoryBoolPreferenceStore();
});

/// Sakelar tersimpan; mati secara bawaan. Gagal membaca/menyimpan: pilihan
/// sesi ini tetap dipakai, tanpa pesan.
class BoolPreferenceNotifier extends Notifier<bool> {
  BoolPreferenceNotifier(this.storageKey);

  final String storageKey;
  bool _chosenThisSession = false;

  @override
  bool build() {
    unawaited(_load());
    return false;
  }

  Future<void> _load() async {
    try {
      final saved = await ref
          .read(boolPreferenceStoreProvider)
          .read(storageKey);
      if (ref.mounted && saved != null && !_chosenThisSession) state = saved;
    } catch (_) {
      // Bawaan (mati).
    }
  }

  void set(bool value) {
    _chosenThisSession = true;
    state = value;
    unawaited(_save(value));
  }

  Future<void> _save(bool value) async {
    try {
      await ref.read(boolPreferenceStoreProvider).write(storageKey, value);
    } catch (_) {}
  }
}
