import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/dio_client.dart';
import '../api/token_store.dart';
import '../config/app_config.dart';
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

/// Penyimpanan token (belum dipakai di app-v0.1.2).
final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

/// Repository aktif. Ganti implementasi di sini (atau override di test);
/// UI hanya bergantung pada [HyeraRepository].
final hyeraRepositoryProvider = Provider<HyeraRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  switch (config.repositoryMode) {
    case RepositoryMode.server:
      final dio = buildHyeraDio(config);
      ref.onDispose(dio.close);
      return HttpHyeraRepository(dio);
    case RepositoryMode.mock:
      return MockHyeraRepository(
        scenario: () => ref.read(mockScenarioProvider),
      );
  }
});

final healthProvider = FutureProvider<HealthStatus>(
  (ref) => ref.watch(hyeraRepositoryProvider).health(),
);

final meProvider = FutureProvider<Me>(
  (ref) => ref.watch(hyeraRepositoryProvider).me(),
);
