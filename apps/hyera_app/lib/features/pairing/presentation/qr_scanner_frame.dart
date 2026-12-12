import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/hyera_icons.dart';

/// Overlay pemindai: bingkai sudut + petunjuk + jalan keluar ke input manual.
/// Murni presentasi; tidak menyentuh kamera atau validator.
class QrScannerFrame extends StatelessWidget {
  const QrScannerFrame({super.key, required this.onManual});

  /// Kembali ke Pairing untuk mengetik kode (sama dengan tombol kembali).
  final VoidCallback onManual;

  static const String instruction = 'Arahkan kamera ke QR pairing HYERA';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: ExcludeSemantics(
            child: CustomPaint(painter: _FramePainter(color: scheme.primary)),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(SanctuarySpacing.screen),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(SanctuarySpacing.md),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        instruction,
                        style: textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: SanctuarySpacing.xs),
                      TextButton.icon(
                        onPressed: onManual,
                        icon: const HyeraIcon(HyeraIcons.keyboard),
                        label: const Text('Ketik kode manual'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final side = (size.shortestSide * 0.62).clamp(160.0, 320.0);
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.42),
      width: side,
      height: side,
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const arm = 32.0;
    const r = 20.0;
    Path corner(Offset c, double dx, double dy) => Path()
      ..moveTo(c.dx + dx * arm, c.dy)
      ..lineTo(c.dx + dx * r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + dy * r)
      ..lineTo(c.dx, c.dy + dy * arm);
    canvas
      ..drawPath(corner(rect.topLeft, 1, 1), paint)
      ..drawPath(corner(rect.topRight, -1, 1), paint)
      ..drawPath(corner(rect.bottomLeft, 1, -1), paint)
      ..drawPath(corner(rect.bottomRight, -1, -1), paint);
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.color != color;
}
