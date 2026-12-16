import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_failure.dart';
import '../backend/models.dart';
import '../backend/repository_providers.dart';
import '../config/app_config.dart';

enum SessionStatus { loading, signedOut, signedIn }

class SessionState {
  const SessionState(this.status, {this.notice});

  final SessionStatus status;

  /// Pesan untuk layar Pairing (mis. sesi dicabut, logout tanpa server).
  final String? notice;
}

/// Status sesi perangkat. Sumber kebenaran: ada/tidaknya token di
/// `TokenStore`. Server tetap otoritatif; `401` mengakhiri sesi lokal.
class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() {
    Future.microtask(_load);
    return const SessionState(SessionStatus.loading);
  }

  Future<void> _load() async {
    final token = await ref.read(tokenStoreProvider).readAccessToken();
    if (!ref.mounted || state.status != SessionStatus.loading) return;
    state = SessionState(
      token == null ? SessionStatus.signedOut : SessionStatus.signedIn,
    );
  }

  /// Pairing dengan kode 8 karakter kanonik. Melempar [ApiFailure] bila
  /// gagal (UI menampilkan `safeMessage`).
  Future<void> pair({required String code, required String deviceName}) async {
    final result = await ref
        .read(hyeraRepositoryProvider)
        .enroll(
          EnrollRequest(
            pairingCode: code,
            deviceName: deviceName,
            appVersion: AppConfig.appVersion,
          ),
        );
    await ref.read(tokenStoreProvider).writeAccessToken(result.accessToken);
    if (!ref.mounted) return;
    state = const SessionState(SessionStatus.signedIn);
  }

  /// Logout: cabut di server, lalu hapus token lokal apa pun hasilnya.
  /// [deviceId] (dari `me`) dipakai untuk instruksi CLI bila server tidak
  /// terjangkau. Mengembalikan `true` bila server mengonfirmasi pencabutan.
  Future<bool> logout({String? deviceId}) async {
    var serverConfirmed = false;
    try {
      await ref.read(hyeraRepositoryProvider).logout();
      serverConfirmed = true;
    } on ApiFailure catch (f) {
      // 401: token sudah tidak berlaku di server (dicabut/kedaluwarsa).
      serverConfirmed = f.code == ApiErrorCode.unauthorized;
    }
    await ref.read(tokenStoreProvider).clear();
    if (!ref.mounted) return serverConfirmed;
    final shortId = deviceId == null
        ? '<device_id>'
        : deviceId.split('-').first;
    state = SessionState(
      SessionStatus.signedOut,
      notice: serverConfirmed
          ? 'Berhasil logout. Perangkat ini sudah dicabut di server.'
          : 'Token di HP sudah dihapus, tetapi server tidak terjangkau. '
                'Cabut perangkat ini lewat CLI owner: '
                'python -m gateway revoke (ID berawalan $shortId).',
    );
    return serverConfirmed;
  }

  /// Pesan untuk layar Pairing tanpa mengubah status (mis. isi Bagikan yang
  /// ditolak karena HP belum terhubung). Hanya berlaku saat belum login.
  void showNotice(String notice) {
    if (state.status != SessionStatus.signedOut) return;
    state = SessionState(SessionStatus.signedOut, notice: notice);
  }

  /// Dipanggil saat endpoint ber-auth menjawab `401`.
  Future<void> onUnauthorized() async {
    await ref.read(tokenStoreProvider).clear();
    if (!ref.mounted || state.status == SessionStatus.signedOut) return;
    state = const SessionState(
      SessionStatus.signedOut,
      notice: 'Sesi berakhir atau perangkat dicabut. Silakan pairing ulang.',
    );
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);
