import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../backend/repository_providers.dart';
import '../config/app_config.dart';

/// Penyimpanan satu preferensi tema (D5, R6/R7). Bukan data pribadi dan
/// bukan isi chat: ADR-APP-005 tetap berlaku (tanpa database lokal).
abstract interface class ThemePreferenceStore {
  /// `null` bila belum pernah disimpan.
  Future<ThemeMode?> read();
  Future<void> write(ThemeMode mode);

  /// `true` bila membaca butuh waktu (Keystore): frame pertama ditahan
  /// sebentar agar tidak berkedip dengan tema yang salah.
  bool get holdsFirstFrame;
}

String _encode(ThemeMode m) => m.name;

ThemeMode? _decode(String? raw) => switch (raw) {
  'system' => ThemeMode.system,
  'light' => ThemeMode.light,
  'dark' => ThemeMode.dark,
  _ => null,
};

/// `flutter_secure_storage` (sudah dipakai untuk token; tanpa dependensi
/// baru, R7). Kunci terpisah dari token: logout menghapus token saja,
/// sehingga tema tetap ada setelah Keluar (R6).
class SecureThemePreferenceStore implements ThemePreferenceStore {
  SecureThemePreferenceStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const key = 'hyera_theme_mode';

  final FlutterSecureStorage _storage;

  @override
  Future<ThemeMode?> read() async => _decode(await _storage.read(key: key));

  @override
  Future<void> write(ThemeMode mode) =>
      _storage.write(key: key, value: _encode(mode));

  @override
  bool get holdsFirstFrame => true;
}

/// Mode mock/test: in-memory (seperti token demo, tidak ditulis ke Keystore).
class InMemoryThemePreferenceStore implements ThemePreferenceStore {
  InMemoryThemePreferenceStore({ThemeMode? initial, this.failWrites = false})
    : _value = initial == null ? null : _encode(initial);

  String? _value;

  /// Simulasi gagal menulis (test catatan Settings).
  bool failWrites;

  @override
  Future<ThemeMode?> read() async => _decode(_value);

  @override
  Future<void> write(ThemeMode mode) async {
    if (failWrites) throw StateError('write failed');
    _value = _encode(mode);
  }

  @override
  bool get holdsFirstFrame => false;
}

/// Server → Keystore. Mock (demo) dan konfigurasi build yang ditolak
/// (aplikasi hanya menampilkan layar error) → in-memory.
final themePreferenceStoreProvider = Provider<ThemePreferenceStore>((ref) {
  final config = ref.watch(appConfigProvider);
  return config.isValid && config.repositoryMode == RepositoryMode.server
      ? SecureThemePreferenceStore()
      : InMemoryThemePreferenceStore();
});

/// Batas menahan frame pertama saat membaca tema tersimpan.
const themeLoadTimeout = Duration(milliseconds: 500);

/// Pilihan tema (sistem/terang/gelap), tersimpan di perangkat (D5).
///
/// Saat dibuat, nilai tersimpan dibaca; bila penyimpanan lambat (Keystore)
/// frame pertama ditahan maksimal [themeLoadTimeout] sehingga tidak ada
/// kilatan tema salah. Gagal/kosong → Sistem tanpa pesan.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  bool _chosenThisSession = false;

  @override
  ThemeMode build() {
    unawaited(_load());
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final store = ref.read(themePreferenceStoreProvider);
    final binding = WidgetsBinding.instance;
    final hold = store.holdsFirstFrame && !binding.firstFrameRasterized;
    if (hold) binding.deferFirstFrame();
    try {
      final saved = await store.read().timeout(themeLoadTimeout);
      if (ref.mounted && saved != null && !_chosenThisSession) state = saved;
    } catch (_) {
      // Gagal membaca → Sistem, tanpa pesan (spesifikasi S05 D5).
    } finally {
      if (hold) binding.allowFirstFrame();
    }
  }

  /// Tema berganti seketika; lalu disimpan. Gagal simpan → tema tetap
  /// dipakai sesi ini dan [themeSaveFailedProvider] menyala.
  void set(ThemeMode mode) {
    _chosenThisSession = true;
    state = mode;
    unawaited(_save(mode));
  }

  Future<void> _save(ThemeMode mode) async {
    final failed = ref.read(themeSaveFailedProvider.notifier);
    try {
      await ref.read(themePreferenceStoreProvider).write(mode);
      if (ref.mounted) failed.set(false);
    } catch (_) {
      if (ref.mounted) failed.set(true);
    }
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Penyimpanan tema terakhir gagal (menampilkan catatan di Settings sampai
/// penyimpanan berikutnya berhasil).
class ThemeSaveFailedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final themeSaveFailedProvider = NotifierProvider<ThemeSaveFailedNotifier, bool>(
  ThemeSaveFailedNotifier.new,
);
