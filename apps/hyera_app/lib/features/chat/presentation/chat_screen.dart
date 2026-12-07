import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/repository_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/hyera_persona.dart';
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
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const _ChatTitle(demo: false)),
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
    final isMock =
        ref.watch(appConfigProvider).repositoryMode == RepositoryMode.mock;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: _ChatTitle(demo: isMock)),
      body: ContentWidth(
        child: Column(
          children: [
            Expanded(
              child: entries.isEmpty
                  ? EmptyView(
                      icon: Icons.chat_bubble_outline,
                      title: 'Belum ada pesan',
                      message: isMock
                          ? 'Pesan di sini dijawab oleh mock sintetis, bukan '
                                'HYERA sungguhan.'
                          : 'Tulis pesan untuk memulai.',
                    )
                  : SelectionArea(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(SanctuarySpacing.screen),
                        itemCount: entries.length,
                        itemBuilder: (_, i) => _EntryTile(entry: entries[i]),
                      ),
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  SanctuarySpacing.md,
                  SanctuarySpacing.xs,
                  SanctuarySpacing.md,
                  SanctuarySpacing.xs,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: 'Tulis pesan…',
                          labelText: 'Pesan',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              SanctuaryRadius.composer,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              SanctuaryRadius.composer,
                            ),
                            borderSide: BorderSide(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              SanctuaryRadius.composer,
                            ),
                            borderSide: BorderSide(
                              color: Theme.of(context).colorScheme.primary,
                              width: 2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: SanctuarySpacing.lg,
                            vertical: SanctuarySpacing.sm,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: SanctuarySpacing.xs),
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

/// Judul Chat: avatar persona + nama; penanda mode demo hanya di mock.
class _ChatTitle extends StatelessWidget {
  const _ChatTitle({required this.demo});

  final bool demo;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const HyeraPersona.chatAvatar(),
        const SizedBox(width: SanctuarySpacing.sm),
        Flexible(
          child: Text(
            demo ? 'Chat (demo)' : 'Chat',
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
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
      padding: const EdgeInsets.only(bottom: SanctuarySpacing.md),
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
                child: _AssistantText(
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

/// Jawaban asisten: teks bersih di atas latar (tanpa bubble) dengan avatar.
class _AssistantText extends StatelessWidget {
  const _AssistantText({required this.text, this.footer});

  final String text;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HyeraPersona.chatAvatar(),
          const SizedBox(width: SanctuarySpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: textTheme.bodyLarge),
                if (footer != null)
                  Text(
                    footer!,
                    style: textTheme.labelSmall?.copyWith(color: muted),
                  ),
              ],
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
      ChatEntryStatus.unknown => ('Belum diketahui', Icons.help_outline),
      ChatEntryStatus.cancelled => ('Dibatalkan', Icons.cancel_outlined),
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
  });

  final Color color;
  final Color textColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(SanctuaryRadius.card),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [Text(text, style: TextStyle(color: textColor))],
          ),
        ),
      ),
    );
  }
}
