import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:hyera_app/core/api/token_store.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/backend/models.dart';
import 'package:hyera_app/core/backend/repository_providers.dart';
import 'package:hyera_app/core/session/pairing_code.dart';
import 'package:hyera_app/features/chat/presentation/chat_controller.dart';

/// Mock gateway tanpa latensi dengan skenario yang bisa diubah dari test.
class TestBackend {
  TestBackend({
    DateTime Function()? now,
    this.textChat = true,
    this.attachments = false,
    this.voiceNotes = false,
    this.financeRead = false,
    this.policy = const PollPolicy(
      initialDelay: Duration.zero,
      maxDelay: Duration.zero,
    ),
  }) : _now = now;

  final PollPolicy policy;

  final DateTime Function()? _now;
  final bool textChat;
  final bool attachments;
  final bool voiceNotes;
  final bool financeRead;
  MockScenario scenario = MockScenario.normal;
  final tokens = InMemoryTokenStore();
  late final MockHyeraRepository repo = MockHyeraRepository(
    tokenStore: tokens,
    latency: Duration.zero,
    scenario: () => scenario,
    now: _now,
    textChat: textChat,
    attachments: attachments,
    voiceNotes: voiceNotes,
    financeRead: financeRead,
  );
  int _next = 0;

  String nextId() => 'msg-demo-${(++_next).toString().padLeft(3, '0')}';

  /// Meniru pairing yang sudah dilakukan: token tersimpan di [tokens].
  Future<EnrollResult> signIn({String deviceName = 'HP Uji'}) async {
    final code = repo.issuePairingCode();
    final result = await repo.enroll(
      EnrollRequest(
        pairingCode: PairingCode.normalize(code)!,
        deviceName: deviceName,
        appVersion: 'test',
      ),
    );
    await tokens.writeAccessToken(result.accessToken);
    return result;
  }

  List<Override> get overrides => [
    baseRepositoryProvider.overrideWithValue(repo),
    tokenStoreProvider.overrideWithValue(tokens),
    pollPolicyProvider.overrideWithValue(policy),
    chatClockProvider.overrideWithValue(_now ?? DateTime.now),
    clientMessageIdFactoryProvider.overrideWithValue(nextId),
  ];
}
