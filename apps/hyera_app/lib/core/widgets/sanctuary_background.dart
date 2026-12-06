import 'package:flutter/material.dart';

import '../theme/sanctuary_theme.dart';

/// Latar Pure Sanctuary: gradient + awan lembut dari shape bawaan Flutter.
/// Statis (tanpa animasi, tanpa BackdropFilter), dikeluarkan dari semantics.
class SanctuaryBackground extends StatelessWidget {
  const SanctuaryBackground({
    super.key,
    required this.child,
    this.clouds = true,
  });

  final Widget child;

  /// Awan dekoratif; matikan di layar baca panjang (mis. Chat).
  final bool clouds;

  @override
  Widget build(BuildContext context) {
    final sanctuary = SanctuaryTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: sanctuary.backgroundGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (clouds)
            ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _CloudsPainter(color: sanctuary.cloud),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class _CloudsPainter extends CustomPainter {
  const _CloudsPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.7);
    void cloud(double cx, double cy, double w) {
      final h = w * 0.34;
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: w, height: h),
            Radius.circular(h / 2),
          ),
          paint,
        )
        ..drawCircle(Offset(cx - w * 0.15, cy - h * 0.35), h * 0.5, paint)
        ..drawCircle(Offset(cx + w * 0.12, cy - h * 0.45), h * 0.6, paint);
    }

    cloud(size.width * 0.18, size.height * 0.16, size.width * 0.34);
    cloud(size.width * 0.86, size.height * 0.30, size.width * 0.30);
  }

  @override
  bool shouldRepaint(_CloudsPainter old) => old.color != color;
}
