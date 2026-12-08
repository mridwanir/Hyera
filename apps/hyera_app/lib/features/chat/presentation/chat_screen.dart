import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MaxLengthEnforcement;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/repository_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/hyera_persona.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/chat_entry.dart';
import 'chat_controller.dart';
import 'chat_widgets.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with WidgetsBindingObserver {
  final _input = TextEditingController();
  final _inputFocus = FocusNode();
  final _scroll = ScrollController();
  bool _historyRequested = false;
  int _lastCount = 0;
  String? _lastTail;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _input.addListener(() => setState(() {}));
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.dispose();
    _inputFocus.dispose();
    _input.dispose();
    super.dispose();
  }

  /// App kembali ke depan: muat ulang riwayat (job yang berjalan di
  /// latar direkonsiliasi tanpa kirim ulang).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _historyRequested) {
      unawaited(ref.read(chatControllerProvider.notifier).loadHistory());
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final meta = ref.read(chatMetaProvider);
    if (_scroll.position.pixels <= 80 && meta.hasOlder && !meta.loadingOlder) {
      final before = _scroll.position.maxScrollExtent;
      unawaited(
        ref.read(chatControllerProvider.notifier).loadOlder().then((_) {
          // Pertahankan posisi baca setelah pesan lama ditambahkan di atas.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_scroll.hasClients) return;
            final delta = _scroll.position.maxScrollExtent - before;
            if (delta > 0) _scroll.jumpTo(_scroll.position.pixels + delta);
          });
        }),
      );
    }
  }

  /// Ke bawah saat ada pesan baru, hanya bila pengguna memang di dasar.
  void _followTail(List<ChatEntry> entries) {
    final tail = entries.isEmpty
        ? null
        : '${entries.last.clientMessageId}:${entries.last.status}';
    if (entries.length == _lastCount && tail == _lastTail) return;
    final grew = entries.length != _lastCount;
    _lastCount = entries.length;
    _lastTail = tail;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final p = _scroll.position;
      if (grew || p.maxScrollExtent - p.pixels < 160) {
        _scroll.jumpTo(p.maxScrollExtent);
      }
    });
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty || ref.read(chatBusyProvider)) return;
    _input.clear();
    unawaited(ref.read(chatControllerProvider.notifier).send(text));
  }

  /// "Tulis ulang" (R2): teks pesan yang gagal diproses masuk ke kotak tulis
  /// sebagai draf. Tidak ada yang dikirim sampai pengguna menekan Kirim, dan
  /// pesan itu menjadi pesan **baru** (key baru).
  void _rewrite(String text) {
    _input.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _inputFocus.requestFocus();
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text(ChatCopy.rewriteHint)));
  }

  Widget _unavailable({required Widget body}) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(title: const _ChatTitle(demo: false)),
    body: body,
  );

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final meta = ref.watch(chatMetaProvider);
    final textChat = me.value?.capabilities.textChat;
    if (textChat != true || meta.chatUnavailable) {
      // Server belum/tidak membuka chat (text_chat false atau 503).
      return _unavailable(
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
    if (!_historyRequested) {
      _historyRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(ref.read(chatControllerProvider.notifier).loadHistory());
        }
      });
    }
    final entries = ref.watch(chatControllerProvider);
    final busy = ref.watch(chatBusyProvider);
    final isMock =
        ref.watch(appConfigProvider).repositoryMode == RepositoryMode.mock;
    _followTail(entries);
    final loadingFirst =
        entries.isEmpty && !meta.historyLoaded && meta.historyError == null;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: _ChatTitle(demo: isMock)),
      body: ContentWidth(
        child: Column(
          children: [
            if (meta.historyError != null)
              _HistoryBanner(
                message: meta.historyError!,
                onRetry: () => unawaited(
                  ref.read(chatControllerProvider.notifier).loadHistory(),
                ),
              ),
            Expanded(
              child: loadingFirst
                  ? const LoadingView(label: 'Memuat riwayat…')
                  : entries.isEmpty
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
                        controller: _scroll,
                        padding: const EdgeInsets.all(SanctuarySpacing.screen),
                        itemCount: entries.length + (meta.loadingOlder ? 1 : 0),
                        itemBuilder: (_, i) {
                          if (meta.loadingOlder) {
                            if (i == 0) return const _OlderLoading();
                            return _EntryTile(
                              entry: entries[i - 1],
                              onRewrite: _rewrite,
                            );
                          }
                          return _EntryTile(
                            entry: entries[i],
                            onRewrite: _rewrite,
                          );
                        },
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
                        focusNode: _inputFocus,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: maxMessageLength,
                        maxLengthEnforcement: MaxLengthEnforcement.enforced,
                        buildCounter:
                            (
                              _, {
                              required currentLength,
                              required isFocused,
                              required maxLength,
                            }) => currentLength >= maxMessageLength - 500
                            ? Text('$currentLength/$maxMessageLength')
                            : null,
                        // F-APP-19: Enter menambah baris baru; pesan hanya
                        // terkirim lewat tombol Kirim. Composer tumbuh sampai
                        // [maxLines] lalu isinya bergulir.
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        decoration: InputDecoration(
                          hintText: busy ? 'Menunggu balasan…' : 'Tulis pesan…',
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
                      onPressed: busy || _input.text.trim().isEmpty
                          ? null
                          : _send,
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

class _OlderLoading extends StatelessWidget {
  const _OlderLoading();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: 'Memuat riwayat lama',
    child: const Padding(
      padding: EdgeInsets.only(bottom: SanctuarySpacing.md),
      child: Center(
        child: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    ),
  );
}

class _HistoryBanner extends StatelessWidget {
  const _HistoryBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MaterialBanner(
      backgroundColor: scheme.errorContainer,
      content: Text(
        'Riwayat belum bisa dimuat. $message',
        style: TextStyle(color: scheme.onErrorContainer),
      ),
      actions: [TextButton(onPressed: onRetry, child: const Text('Coba lagi'))],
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
  const _EntryTile({required this.entry, required this.onRewrite});

  final ChatEntry entry;

  /// "Tulis ulang" (R2): hanya mengisi kotak tulis, tidak mengirim.
  final void Function(String text) onRewrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final controller = ref.read(chatControllerProvider.notifier);
    final busy = ref.watch(chatBusyProvider);
    final now = ref.watch(chatClockProvider);
    final hasCard =
        entry.confirmation != null && entry.assistantMessageId != null;
    final status = entry.displayStatus;
    final failedBubble =
        status == MessageDisplayStatus.sendFailed ||
        status == MessageDisplayStatus.processFailed;
    return Padding(
      padding: const EdgeInsets.only(bottom: SanctuarySpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (entry.text.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerRight,
              child: UserBubble(text: entry.text, failed: failedBubble),
            ),
            // Label hilang setelah jawaban datang (R1): fade 180 ms,
            // langsung bila reduced motion.
            AnimatedSwitcher(
              duration: SanctuaryMotion.resolve(context, SanctuaryMotion.micro),
              child: status == null
                  ? const SizedBox.shrink()
                  : Padding(
                      key: ValueKey(status),
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: MessageStatusLine(status: status),
                      ),
                    ),
            ),
            if (status == MessageDisplayStatus.sendFailed)
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.xs,
                  left: SanctuarySpacing.xxl,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FailedMessageActions(
                    entry: entry,
                    busy: busy,
                    now: now,
                    onResend: () =>
                        unawaited(controller.resend(entry.clientMessageId)),
                  ),
                ),
              ),
          ],
          if (entry.canCancel || entry.cancelRequested && entry.isActive)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Align(
                alignment: Alignment.centerRight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (entry.canCancel)
                      TextButton.icon(
                        onPressed: () =>
                            unawaited(controller.cancel(entry.clientMessageId)),
                        icon: const Icon(Icons.stop_circle_outlined),
                        label: const Text('Hentikan'),
                      ),
                    Text(
                      cancelHonestyText,
                      textAlign: TextAlign.end,
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (entry.notice != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Align(
                alignment: Alignment.centerRight,
                // Teks gagal tidak merah di atas gradient: merah hanya ikon.
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline, size: 16, color: scheme.error),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        entry.notice!,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (entry.status == ChatEntryStatus.done && entry.replyText != null)
            Padding(
              padding: const EdgeInsets.only(top: SanctuarySpacing.sm),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AssistantMessage(
                  text: entry.replyText!,
                  footer: entry.partial ? 'Sebagian (partial)' : null,
                ),
              ),
            ),
          if (entry.status == ChatEntryStatus.done && hasCard)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: ConfirmationCard(
                confirmation: entry.confirmation!,
                answer: entry.confirmationAnswer,
                now: now,
                enabled: !busy,
                onAnswer: (a) => unawaited(
                  controller.answerConfirmation(entry.clientMessageId, a),
                ),
              ),
            ),
          if (status == MessageDisplayStatus.processFailed)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Align(
                alignment: Alignment.centerLeft,
                child: MessageProblemCard(
                  kind: MessageProblemKind.processFailed,
                  message: entry.errorMessage,
                  correlationId: entry.correlationId,
                  onAction: () => onRewrite(entry.text),
                ),
              ),
            ),
          if (status == MessageDisplayStatus.uncertain)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Align(
                alignment: Alignment.centerLeft,
                child: MessageProblemCard(
                  kind: MessageProblemKind.uncertain,
                  correlationId: entry.correlationId,
                  onAction: () => unawaited(controller.loadHistory()),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
