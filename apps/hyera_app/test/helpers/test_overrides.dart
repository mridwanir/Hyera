import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/backend/repository_providers.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';

/// Mock tanpa latensi dengan skenario yang bisa diubah dari test.
class TestBackend {
  MockScenario scenario = MockScenario.normal;
  late final MockHyeraRepository repo = MockHyeraRepository(
    latency: Duration.zero,
    scenario: () => scenario,
  );
  int _next = 0;

  String nextId() => 'msg-demo-${(++_next).toString().padLeft(3, '0')}';

  List<Override> get overrides => [
    hyeraRepositoryProvider.overrideWithValue(repo),
    pollPolicyProvider.overrideWithValue(
      const PollPolicy(initialDelay: Duration.zero, maxDelay: Duration.zero),
    ),
    clientMessageIdFactoryProvider.overrideWithValue(nextId),
  ];
}
