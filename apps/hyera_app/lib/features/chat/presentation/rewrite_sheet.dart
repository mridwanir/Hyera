import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/hyera_icons.dart';

/// Copy VD-B22 (`localization-copy.json` blok `appV02`, ID).
abstract final class RewriteCopy {
  static const title = 'Ganti draf yang sedang kamu tulis?';
  static const body =
      'Kotak tulis sudah berisi draf. Kalau diganti, draf itu hilang.';
  static const current = 'Draf sekarang';
  static const failed = 'Pesan yang gagal';
  static const keep = 'Pertahankan draf';
  static const replace = 'Ganti draf';
}

/// Sheet §D2-B: "Tulis ulang" saat kotak tulis berisi draf lain. `true` hanya
/// bila pengguna memilih **Ganti draf**; menutup dengan cara apa pun =
/// mempertahankan.
Future<bool> showRewriteSheet(
  BuildContext context, {
  required String draft,
  required String failed,
}) async {
  final replace = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(SanctuaryRadius.large),
      ),
    ),
    builder: (_) => _RewriteSheet(draft: draft, failed: failed),
  );
  return replace ?? false;
}

class _RewriteSheet extends StatefulWidget {
  const _RewriteSheet({required this.draft, required this.failed});

  final String draft;
  final String failed;

  @override
  State<_RewriteSheet> createState() => _RewriteSheetState();
}

class _RewriteSheetState extends State<_RewriteSheet> {
  /// Satu ketukan satu aksi.
  bool _done = false;

  void _close(bool replace) {
    if (_done) return;
    _done = true;
    Navigator.of(context).pop(replace);
  }

  Widget _preview(ThemeData theme, String label, String text) => Padding(
    padding: const EdgeInsets.only(top: SanctuarySpacing.sm),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
        Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );

  Widget _action(
    ThemeData theme, {
    required HyeraIconData icon,
    required String label,
    required bool replace,
  }) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 56),
    child: ListTile(
      // Fokus awal pada pilihan yang tidak menghilangkan apa pun.
      autofocus: !replace,
      leading: HyeraIcon(
        icon,
        size: SanctuarySizes.icon,
        color: theme.colorScheme.primary,
      ),
      title: Text(label, style: theme.textTheme.bodyLarge),
      onTap: () => _close(replace),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      namesRoute: true,
      scopesRoute: true,
      explicitChildNodes: true,
      label: RewriteCopy.title,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Isi menggulir; dua aksi tetap terlihat.
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  SanctuarySpacing.screen,
                  0,
                  SanctuarySpacing.screen,
                  SanctuarySpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        RewriteCopy.title,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(RewriteCopy.body, style: theme.textTheme.bodyMedium),
                    _preview(theme, RewriteCopy.current, widget.draft),
                    _preview(theme, RewriteCopy.failed, widget.failed),
                  ],
                ),
              ),
            ),
            _action(
              theme,
              icon: HyeraIcons.close,
              label: RewriteCopy.keep,
              replace: false,
            ),
            _action(
              theme,
              icon: HyeraIcons.edit,
              label: RewriteCopy.replace,
              replace: true,
            ),
            const SizedBox(height: SanctuarySpacing.xs),
          ],
        ),
      ),
    );
  }
}
