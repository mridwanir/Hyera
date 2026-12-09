import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_tokens.dart';

/// Copy D6 (`localization-copy.json` blok `appV02`, ID).
abstract final class ReplyCopy {
  static const menuReply = 'Balas';
  static const replyingTo = 'Membalas HYERA';
  static const replyCancel = 'Batalkan balasan';
  static const quoteLabel = 'HYERA';
  static String quoteSemantics(String excerpt) => 'Membalas: $excerpt';
  static const quoteUnavailable = 'Membalas pesan HYERA sebelumnya';
  static const replyTargetMissing = 'Pesan yang dibalas tidak ditemukan.';
  static const sendWithoutQuote = 'Kirim tanpa kutipan';
}

/// Regex sitasi acuan D7-B (screen-specifications). Di `app-v0.2.1` hanya
/// dipakai untuk membuang sitasi dari cuplikan; parser chip D7 (`app-v0.2.2`)
/// menggantikan fungsi ini.
final _citation = RegExp(
  r'\[([^\[\]\n]{1,120}?),[ \t]*(hlm\.?|hal\.?|halaman|p\.|bagian)[ \t]*'
  r'(\d{1,4})(?:[ \t]*[-–][ \t]*(\d{1,4}))?[ \t]*\]',
  caseSensitive: false,
);
final _whitespace = RegExp(r'\s+');
final _letterOrDigit = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Panjang maksimum cuplikan (karakter). Tampilan memotong lagi dengan
/// ellipsis sesuai jumlah baris.
const replyExcerptMaxLength = 200;

/// Cuplikan bersih pesan HYERA untuk kutipan (D6): sitasi `[file, hlm. N]` /
/// `[file, bagian N]` dan spasi berlebih dibuang, lalu dipotong. Bila tanpa
/// sitasi tidak ada lagi huruf/angka, teks asli (dirapikan) yang dipakai.
String replyExcerpt(String text) {
  String collapse(String s) => s.replaceAll(_whitespace, ' ').trim();
  var out = collapse(text.replaceAll(_citation, ''));
  out = out.replaceAllMapped(RegExp(r' ([.,;:!?])'), (m) => m[1]!);
  if (!_letterOrDigit.hasMatch(out)) out = collapse(text);
  if (out.length > replyExcerptMaxLength) {
    out = '${out.substring(0, replyExcerptMaxLength - 1).trimRight()}…';
  }
  return out;
}

/// Latar + garis kiri 3 dp `primary` (dipakai bar dan kutipan).
class _QuoteFrame extends StatelessWidget {
  const _QuoteFrame({
    required this.color,
    required this.borderRadius,
    required this.padding,
    required this.child,
  });

  final Color color;
  final BorderRadius borderRadius;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: ColoredBox(
        color: color,
        child: Stack(
          children: [
            Padding(padding: padding, child: child),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 3,
              child: ColoredBox(color: Theme.of(context).colorScheme.primary),
            ),
          ],
        ),
      ),
    );
  }
}

/// `ReplyPreviewBar` (D6): di atas kotak tulis. "Membalas HYERA" + cuplikan
/// (1 baris; 2 baris bila lebar ≥ 412 atau teks diperbesar) + ✕ 48 dp
/// "Batalkan balasan".
class ReplyPreviewBar extends StatelessWidget {
  const ReplyPreviewBar({
    super.key,
    required this.excerpt,
    required this.onCancel,
  });

  final String excerpt;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 412;
    final large = MediaQuery.textScalerOf(context).scale(10) >= 15;
    return _QuoteFrame(
      color: scheme.surfaceContainer,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(SanctuaryRadius.medium),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              container: true,
              label: ReplyCopy.quoteSemantics(excerpt),
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ReplyCopy.replyingTo,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  Text(
                    excerpt,
                    maxLines: wide || large ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: ReplyCopy.replyCancel,
            style: IconButton.styleFrom(
              minimumSize: const Size(
                SanctuarySizes.touchTargetMin,
                SanctuarySizes.touchTargetMin,
              ),
            ),
            icon: const Icon(Icons.close),
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}

/// `QuotedReply` (D6): kutipan di dalam bubble user di atas teks. [excerpt]
/// `null` = pesan asli belum dimuat → teks generik, tidak bisa diketuk (K-2).
class QuotedReply extends StatelessWidget {
  const QuotedReply({super.key, required this.excerpt, this.onTap});

  final String? excerpt;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final known = excerpt != null;
    final tap = known ? onTap : null;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          ReplyCopy.quoteLabel,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
        Text(
          excerpt ?? ReplyCopy.quoteUnavailable,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            fontStyle: known ? null : FontStyle.italic,
          ),
        ),
      ],
    );
    return Semantics(
      container: true,
      button: tap != null,
      label: known
          ? ReplyCopy.quoteSemantics(excerpt!)
          : ReplyCopy.quoteUnavailable,
      onTap: tap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(SanctuaryRadius.small),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: tap != null ? SanctuarySizes.touchTargetMin : 0,
            ),
            child: _QuoteFrame(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(SanctuaryRadius.small),
              padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}

/// Jarak geser yang memicu Balas (D6, R4).
const swipeReplyThreshold = 64.0;

/// Batas pesan mengikuti jari.
const swipeReplyMaxOffset = 72.0;

/// Sudut maksimum terhadap sumbu horizontal agar geser dianggap Balas.
const _swipeMaxAngle = math.pi / 6; // 30°

/// Drag horizontal yang hanya menang di arena bila arahnya ke **kanan** dan
/// sudutnya < 30°. Selain itu gulir vertikal daftar yang menang.
class _RightSwipeRecognizer extends HorizontalDragGestureRecognizer {
  _RightSwipeRecognizer({super.debugOwner});

  Offset? _start;
  Offset _last = Offset.zero;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _start = event.position;
    _last = event.position;
    super.addAllowedPointer(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) _last = event.position;
    super.handleEvent(event);
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    final start = _start;
    if (start == null) return false;
    final d = _last - start;
    if (d.dx <= 0) return false;
    if (math.atan2(d.dy.abs(), d.dx) >= _swipeMaxAngle) return false;
    return d.dx > computeHitSlop(pointerDeviceKind, gestureSettings);
  }
}

/// `SwipeToReply` (D6): geser kanan pada jawaban HYERA. Pesan mengikuti jari
/// (maks 72 dp), ikon balas muncul seiring jarak, getar ringan sekali saat
/// lewat 64 dp; dilepas di atas ambang → [onReply]. Kembali 180 ms (reduced
/// motion: langsung). [onReply] `null` → tanpa gestur.
class SwipeToReply extends StatefulWidget {
  const SwipeToReply({super.key, required this.onReply, required this.child});

  final VoidCallback? onReply;
  final Widget child;

  @override
  State<SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<SwipeToReply>
    with SingleTickerProviderStateMixin {
  late final AnimationController _offset;
  bool _passed = false;

  @override
  void initState() {
    super.initState();
    _offset = AnimationController(vsync: this, upperBound: swipeReplyMaxOffset);
  }

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  void _update(DragUpdateDetails d) {
    _offset.value = (_offset.value + d.delta.dx).clamp(
      0.0,
      swipeReplyMaxOffset,
    );
    if (!_passed && _offset.value >= swipeReplyThreshold) {
      _passed = true;
      HapticFeedback.lightImpact();
    }
  }

  void _onEnd(DragEndDetails _) => _end();

  void _end() {
    final fire = _offset.value >= swipeReplyThreshold;
    _passed = false;
    final duration = SanctuaryMotion.resolve(context, SanctuaryMotion.micro);
    if (duration == Duration.zero) {
      _offset.value = 0;
    } else {
      _offset.animateTo(0, duration: duration, curve: Curves.easeOutCubic);
    }
    if (fire) widget.onReply?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onReply == null) return widget.child;
    final primary = Theme.of(context).colorScheme.primary;
    return RawGestureDetector(
      gestures: {
        _RightSwipeRecognizer:
            GestureRecognizerFactoryWithHandlers<_RightSwipeRecognizer>(
              () => _RightSwipeRecognizer(debugOwner: this),
              (r) {
                r
                  ..onUpdate = _update
                  ..onEnd = _onEnd
                  ..onCancel = _end;
              },
            ),
      },
      child: AnimatedBuilder(
        animation: _offset,
        child: widget.child,
        builder: (context, child) {
          final dx = _offset.value;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              if (dx > 0)
                Positioned(
                  left: dx * 0.5 - 28,
                  top: AppSpacing.sm,
                  child: ExcludeSemantics(
                    child: Opacity(
                      opacity: math.min(1, dx / swipeReplyThreshold),
                      child: Icon(Icons.reply, size: 24, color: primary),
                    ),
                  ),
                ),
              Transform.translate(offset: Offset(dx, 0), child: child),
            ],
          );
        },
      ),
    );
  }
}
