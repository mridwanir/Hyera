import 'package:flutter/material.dart';

import '../../../core/widgets/state_views.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chat')),
      body: const EmptyView(
        icon: Icons.chat_bubble_outline,
        title: 'Belum ada pesan',
        message: 'Chat belum terhubung ke HYERA.',
      ),
    );
  }
}
