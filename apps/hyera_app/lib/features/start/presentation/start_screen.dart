import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/hyera_persona.dart';
import '../../../core/widgets/sanctuary_background.dart';

/// Layar `/start`: wordmark + persona + "Memeriksa sesi…". Tidak ada delay
/// buatan; layar hilang segera setelah status sesi diketahui (redirect
/// router, tidak diubah).
class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  static const String label = 'Memeriksa sesi…';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SanctuaryBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(SanctuarySpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const HyeraPersona.hero(),
                  const SizedBox(height: SanctuarySpacing.lg),
                  Text('HYERA', style: textTheme.displaySmall),
                  const SizedBox(height: SanctuarySpacing.lg),
                  Semantics(
                    liveRegion: true,
                    label: label,
                    child: ExcludeSemantics(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: SanctuarySpacing.sm,
                        runSpacing: SanctuarySpacing.xs,
                        children: [
                          const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                          Text(label, style: textTheme.bodyLarge),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
