import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show FocusSemanticEvent;

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../domain/source_parser.dart';

/// Copy D7 (`localization-copy.json` blok `appV02`, ID).
abstract final class SourceCopy {
  static const sources = 'Sumber';
  static const partial = 'Sebagian sumber tidak terbaca.';
  static String more(int count) => '+$count lainnya';
  static String moreSemantics(int count) => 'Tampilkan $count sumber lainnya';
}

/// Jumlah chip sebelum "+N lainnya".
const sourceChipsCollapsed = 3;

/// `SourceChipRow` (D7): label "Sumber", chip (tidak bisa diketuk, K-4), dan
/// catatan `partial`. Tanpa sumber: hanya catatan, tanpa label (T8).
///
/// "Sumber" dan catatan memakai warna teks utama, bukan `textMuted`: keduanya
/// di atas gradient (VD-B14, kontras AA).
class SourceChipRow extends StatefulWidget {
  const SourceChipRow({
    super.key,
    required this.sources,
    this.partial = false,
    this.expanded = false,
    this.onExpand,
  });

  final List<SourceRef> sources;
  final bool partial;

  /// Status "diperluas" disimpan pemanggil (per pesan).
  final bool expanded;
  final VoidCallback? onExpand;

  @override
  State<SourceChipRow> createState() => _SourceChipRowState();
}

class _SourceChipRowState extends State<SourceChipRow> {
  /// Chip pertama yang baru muncul setelah "+N".
  final _firstRevealed = GlobalKey();

  /// Fokus pembaca layar pindah ke chip ke-4, bukan hilang bersama "+N".
  void _expand() {
    widget.onExpand?.call();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _firstRevealed.currentContext?.findRenderObject()?.sendSemanticsEvent(
        const FocusSemanticEvent(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final sources = widget.sources;
    if (sources.isEmpty && !widget.partial) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final onGradient = theme.colorScheme.onSurface;
    final hidden = widget.expanded ? 0 : sources.length - sourceChipsCollapsed;
    final shown = hidden > 0 ? sourceChipsCollapsed : sources.length;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (sources.isNotEmpty) ...[
            Semantics(
              container: true,
              child: Text(
                SourceCopy.sources,
                style: theme.textTheme.labelMedium?.copyWith(color: onGradient),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (var i = 0; i < shown; i++)
                  _SourceChip(
                    key: i == sourceChipsCollapsed
                        ? _firstRevealed
                        : ValueKey(i),
                    source: sources[i],
                  ),
                if (hidden > 0) _MoreChip(count: hidden, onTap: _expand),
              ],
            ),
          ],
          if (widget.partial)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Semantics(
                container: true,
                child: Text(
                  SourceCopy.partial,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: onGradient,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Satu chip = satu node pembaca layar; ikon dan teks tidak dibaca terpisah.
class _SourceChip extends StatelessWidget {
  const _SourceChip({super.key, required this.source});

  final SourceRef source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      container: true,
      label: source.semanticsLabel,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(SanctuaryRadius.pill),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SanctuarySpacing.sm,
              vertical: SanctuarySpacing.xxs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                HyeraIcon(
                  HyeraIcons.doc,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: SanctuarySpacing.xxs),
                Flexible(
                  child: Text(
                    source.chipText,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "+N lainnya": satu-satunya chip yang bisa diketuk (target 48 dp, tepi
/// putus-putus).
class _MoreChip extends StatelessWidget {
  const _MoreChip({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      container: true,
      button: true,
      label: SourceCopy.moreSemantics(count),
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: CustomPaint(
            painter: _DashedPillPainter(scheme.outline),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: SanctuarySizes.touchTargetMin,
                minHeight: SanctuarySizes.touchTargetMin,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SanctuarySpacing.sm,
                  vertical: SanctuarySpacing.xxs,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    SourceCopy.more(count),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedPillPainter extends CustomPainter {
  const _DashedPillPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.5);
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final PathMetric metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 7) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPillPainter old) => old.color != color;
}
