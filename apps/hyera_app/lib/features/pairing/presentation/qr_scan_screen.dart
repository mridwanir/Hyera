import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/session/pairing_code.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../../core/widgets/state_views.dart';
import 'qr_scanner_frame.dart';

/// Hasil membaca satu batch nilai QR.
sealed class QrOutcome {
  const QrOutcome();
}

class QrAccepted extends QrOutcome {
  const QrAccepted(this.code);

  final String code;
}

class QrRejected extends QrOutcome {
  const QrRejected();
}

class QrNothing extends QrOutcome {
  const QrNothing();
}

/// Hanya `hyera-pair:v1:<KODE>` yang diterima. QR lain ditolak dan isinya
/// tidak pernah dibuka sebagai URL atau ditampilkan.
QrOutcome evaluateQrValues(Iterable<String?> values) {
  var sawValue = false;
  for (final v in values) {
    if (v == null || v.isEmpty) continue;
    sawValue = true;
    final code = PairingCode.fromQr(v);
    if (code != null) return QrAccepted(code);
  }
  return sawValue ? const QrRejected() : const QrNothing();
}

/// Pemindai QR pairing. Kamera hanya hidup selama layar ini terbuka dan
/// dihentikan begitu kode valid terbaca. Mengembalikan kode 8 karakter
/// lewat `context.pop`.
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _done = false;
  bool _showRejected = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_done) return;
    switch (evaluateQrValues(capture.barcodes.map((b) => b.rawValue))) {
      case QrAccepted(:final code):
        _done = true;
        await _controller.stop();
        if (mounted) context.pop(code);
      case QrRejected():
        if (mounted && !_showRejected) setState(() => _showRejected = true);
      case QrNothing():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pindai QR pairing')),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => ColoredBox(
              color: Theme.of(context).colorScheme.surface,
              child: ErrorView(
                title: 'Kamera tidak tersedia',
                message:
                    error.errorCode == MobileScannerErrorCode.permissionDenied
                    ? 'Izin kamera ditolak. Kembali dan ketik kode pairing '
                          'secara manual.'
                    : 'Kamera tidak bisa dibuka. Kembali dan ketik kode '
                          'pairing secara manual.',
                onRetry: () => context.pop(),
              ),
            ),
          ),
          QrScannerFrame(onManual: () => context.pop()),
          if (_showRejected)
            Positioned(
              left: AppSpacing.md,
              right: AppSpacing.md,
              top: AppSpacing.md,
              child: Semantics(
                liveRegion: true,
                child: Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        HyeraIcon(
                          HyeraIcons.alert,
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'QR ini bukan kode pairing HYERA.',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
