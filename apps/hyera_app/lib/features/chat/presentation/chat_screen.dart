import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/repository_providers.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/chat_entry.dart';
import 'chat_controller.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    unawaited(ref.read(chatControllerProvider.notifier).send(text));
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final textChat = me.value?.capabilities.textChat;
    if (textChat != true) {
      // Server belum mendukung chat (gateway-v0.1.0: text_chat false).
      return Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: me.isLoading && !me.hasValue
            ? const LoadingView()
            : me.hasError && !me.hasValue
            ? ErrorView(
                message: 'Status chat belum bisa dimuat.',
                onRetry: () => ref.invalidate(meProvider),
              )
            : const EmptyView(
                icon: Icons.chat_bubble_outline,
                title: 'Chat belum tersedia',
                message:
                    'Server HYERA belum membuka chat untuk aplikasi. Gunakan '
                    'Telegram untuk sementara.',
              ),
      );
    }
    final entries = ref.watch(chatControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Chat (demo)')),
      body: ContentWidth(
        child: Column(
          children: [
            Expanded(
              child: entries.isEmpty
                  ? const EmptyView(
                      icon: Icons.chat_bubble_outline,
                      title: 'Belum ada pesan',
                      message:
                          'Pesan di sini dijawab oleh mock sintetis, bukan '
                          'HYERA sungguhan.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: entries.length,
                      itemBuilder: (_, i) => _EntryTile(entry: entries[i]),
                    ),
            ),
            const Divider(height: 1),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'Tulis pesan…',
                          labelText: 'Pesan',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconButton.filled(
                      tooltip: 'Kirim',
                      onPressed: _input.text.trim().isEmpty ? null : _send,
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryTile extends ConsumerWidget {
  const _EntryTile({required this.entry});

  final ChatEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: _Bubble(
              color: scheme.primaryContainer,
              textColor: scheme.onPrimaryContainer,
              text: entry.text,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: _StatusLabel(entry: entry),
          ),
          if (entry.status == ChatEntryStatus.done && entry.replyText != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Align(
                alignment: Alignment.centerLeft,
                child: _Bubble(
                  color: scheme.surfaceContainerHigh,
                  textColor: scheme.onSurface,
                  text: entry.replyText!,
                  footer: entry.partial ? 'Sebagian (partial)' : null,
                ),
              ),
            ),
          if (entry.status == ChatEntryStatus.error)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Card(
                color: scheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.errorMessage ?? 'Terjadi kesalahan.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onErrorContainer,
                        ),
                      ),
                      if (entry.correlationId != null)
                        Text(
                          'ID: ${entry.correlationId}',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onErrorContainer,
                          ),
                        ),
                      if (entry.canResend)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => unawaited(
                              ref
                                  .read(chatControllerProvider.notifier)
                                  .resend(entry.clientMessageId),
                            ),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Kirim ulang'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.entry});

  final ChatEntry entry;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (entry.status) {
      ChatEntryStatus.sending => ('Mengirim…', Icons.schedule),
      ChatEntryStatus.queued => ('Antre', Icons.hourglass_empty),
      ChatEntryStatus.running => ('Diproses', Icons.autorenew),
      ChatEntryStatus.done => ('Selesai', Icons.done_all),
      ChatEntryStatus.error => ('Gagal', Icons.error_outline),
    };
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      label: 'Status pesan: $label',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.color,
    required this.textColor,
    required this.text,
    this.footer,
  });

  final Color color;
  final Color textColor;
  final String text;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text, style: TextStyle(color: textColor)),
              if (footer != null)
                Text(
                  footer!,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: textColor),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
