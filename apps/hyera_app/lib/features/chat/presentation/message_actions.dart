import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/hyera_icons.dart';
import 'reply_widgets.dart';

/// Copy D3 (`localization-copy.json` blok `appV02`, ID).
abstract final class MessageActionCopy {
  static const copy = 'Salin teks';
  static const select = 'Pilih teks';
  static const copied = 'Disalin';
  static const selectTitle = 'Pilih teks';
  static const close = 'Tutup';
}

/// Jarak SnackBar Chat dari bawah agar mengambang di atas kotak tulis
/// (tidak menutupi tombol Kirim; Chat layar penuh sejak R8).
const _snackBarBottomMargin = 88.0;

/// SnackBar Chat: mengambang di atas kotak tulis, tanpa aksi.
SnackBar chatSnackBar(String text, {Duration? duration}) => SnackBar(
  content: Text(text),
  duration: duration ?? const Duration(seconds: 4),
  behavior: SnackBarBehavior.floating,
  margin: const EdgeInsets.fromLTRB(
    SanctuarySpacing.md,
    0,
    SanctuarySpacing.md,
    _snackBarBottomMargin,
  ),
);

/// Menyalin [text] **apa adanya** (teks bersih asli, termasuk URL/sitasi)
/// lalu menampilkan satu umpan balik "Disalin" (2 dtk, tanpa aksi).
Future<void> copyMessageText(ScaffoldMessengerState? messenger, String text) {
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      chatSnackBar(
        MessageActionCopy.copied,
        duration: const Duration(seconds: 2),
      ),
    );
  return Clipboard.setData(ClipboardData(text: text));
}

/// `MessageActionSheet` (D3/D6): pratinjau 2 baris + Salin teks + Balas +
/// Pilih teks. "Balas" hanya bila [onReply] ada (jawaban HYERA dengan
/// `assistant_message_id`); selain itu baris tidak tampil. Back/geser bawah
/// menutup.
Future<void> showMessageActionSheet(
  BuildContext context,
  String text, {
  VoidCallback? onReply,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(SanctuaryRadius.large),
      ),
    ),
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      return SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SanctuarySpacing.screen,
                0,
                SanctuarySpacing.screen,
                SanctuarySpacing.sm,
              ),
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            _SheetAction(
              icon: HyeraIcons.copy,
              label: MessageActionCopy.copy,
              onTap: () {
                Navigator.of(sheetContext).pop();
                copyMessageText(messenger, text);
              },
            ),
            if (onReply != null)
              _SheetAction(
                icon: HyeraIcons.reply,
                label: ReplyCopy.menuReply,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onReply();
                },
              ),
            _SheetAction(
              icon: HyeraIcons.select,
              label: MessageActionCopy.select,
              onTap: () {
                Navigator.of(sheetContext).pop();
                navigator.push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => SelectTextPage(text: text),
                  ),
                );
              },
            ),
            const SizedBox(height: SanctuarySpacing.xs),
          ],
        ),
      );
    },
  );
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final HyeraIconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: ListTile(
        leading: HyeraIcon(
          icon,
          size: SanctuarySizes.icon,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(label, style: Theme.of(context).textTheme.bodyLarge),
        onTap: onTap,
      ),
    );
  }
}

/// "Pilih teks": tampilan teks penuh yang bisa dipilih sebagian.
class SelectTextPage extends StatelessWidget {
  const SelectTextPage({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(MessageActionCopy.selectTitle),
        leading: IconButton(
          tooltip: MessageActionCopy.close,
          style: IconButton.styleFrom(
            minimumSize: const Size(
              SanctuarySizes.touchTargetMin,
              SanctuarySizes.touchTargetMin,
            ),
          ),
          icon: const HyeraIcon(HyeraIcons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SanctuarySpacing.screen),
          child: SelectableText(
            text,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ),
    );
  }
}

/// Aksi kustom TalkBack "Salin teks" untuk node pesan (dipasang di
/// `Semantics` milik bubble agar tersedia tanpa harus menahan pesan).
Map<CustomSemanticsAction, VoidCallback> copySemanticsAction(
  BuildContext context,
  String text,
) => {
  const CustomSemanticsAction(label: MessageActionCopy.copy): () =>
      copyMessageText(ScaffoldMessenger.maybeOf(context), text),
};

/// Aksi kustom TalkBack "Balas" (D6) langsung di node pesan HYERA.
Map<CustomSemanticsAction, VoidCallback> replySemanticsAction(
  VoidCallback onReply,
) => {const CustomSemanticsAction(label: ReplyCopy.menuReply): onReply};

/// Membungkus satu pesan (bubble user / jawaban HYERA): tahan 500 ms →
/// haptic ringan + [showMessageActionSheet]. [enabled] `false` (mis. pesan
/// `sending`) → tanpa menu.
class MessageActions extends StatelessWidget {
  const MessageActions({
    super.key,
    required this.text,
    required this.child,
    this.enabled = true,
    this.onReply,
  });

  final String text;
  final Widget child;
  final bool enabled;

  /// D6: menampilkan baris "Balas" di menu.
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) {
    if (!enabled || text.isEmpty) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: () {
        HapticFeedback.lightImpact();
        showMessageActionSheet(context, text, onReply: onReply);
      },
      child: child,
    );
  }
}
