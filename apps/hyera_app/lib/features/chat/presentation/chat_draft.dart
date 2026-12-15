import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_controller.dart';

/// Satu draf untuk kotak tulis Home dan Chat (VQA-63): tidak ada yang
/// tertimpa. Hanya di memori; dibersihkan saat sesi berakhir.
class ChatDraftController extends Notifier<TextEditingController> {
  @override
  TextEditingController build() {
    final controller = TextEditingController();
    ref
      ..listen(sessionProvider.select((s) => s.status), (_, next) {
        if (next == SessionStatus.signedOut) controller.clear();
      })
      ..onDispose(controller.dispose);
    return controller;
  }
}

final chatDraftProvider =
    NotifierProvider<ChatDraftController, TextEditingController>(
      ChatDraftController.new,
    );
