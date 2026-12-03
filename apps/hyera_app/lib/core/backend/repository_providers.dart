import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/dio_client.dart';
import '../api/token_store.dart';
import '../config/app_config.dart';
import '../session/session_aware_repository.dart';
import '../session/session_controller.dart';
import 'http_hyera_repository.dart';
import 'hyera_repository.dart';
import 'mock_hyera_repository.dart';
import 'models.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
);

class MockScenarioNotifier extends Notifier<MockScenario> {
  @override
  MockScenario build() => MockScenario.normal;

  void set(MockScenario scenario) => state = scenario;
}

final mockScenarioProvider =
    NotifierProvider<MockScenarioNotifier, MockScenario>(
      MockScenarioNotifier.new,
    );

/// Penyimpanan token: Secure Storage untuk server; in-memory untuk mock
/// (token demo tidak pernah ditulis ke Keystore).
final tokenStoreProvider = Provider<TokenStore>((ref) {
  return ref.watch(appConfigProvider).repositoryMode == RepositoryMode.server
      ? SecureTokenStore()
      : InMemoryTokenStore();
});

/// Repository mentah sesuai mode build. Override provider ini di test.
final baseRepositoryProvider = Provider<HyeraRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  final tokenStore = ref.watch(tokenStoreProvider);
  switch (config.repositoryMode) {
    case RepositoryMode.server:
      final dio = buildHyeraDio(config, tokenStore: tokenStore);
      ref.onDispose(dio.close);
      return HttpHyeraRepository(dio);
    case RepositoryMode.mock:
      return MockHyeraRepository(
        tokenStore: tokenStore,
        scenario: () => ref.read(mockScenarioProvider),
      );
  }
});

/// Repository yang dipakai UI: `401` mengakhiri sesi lokal.
final hyeraRepositoryProvider = Provider<HyeraRepository>(
  (ref) => SessionAwareRepository(
    ref.watch(baseRepositoryProvider),
    onUnauthorized: () => ref.read(sessionProvider.notifier).onUnauthorized(),
  ),
);

final healthProvider = FutureProvider<HealthStatus>(
  (ref) => ref.watch(hyeraRepositoryProvider).health(),
);

/// Profil perangkat; dimuat ulang setiap status sesi berubah.
final meProvider = FutureProvider<Me>((ref) {
  ref.watch(sessionProvider.select((s) => s.status));
  return ref.watch(hyeraRepositoryProvider).me();
});
