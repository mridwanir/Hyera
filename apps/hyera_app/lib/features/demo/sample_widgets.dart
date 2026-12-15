import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/theme/sanctuary_theme.dart';
import '../../core/widgets/frosted_surface.dart';
import 'sample_copy.dart';
import 'sample_mode.dart';

/// Satu-satunya "aksi" kartu contoh: penjelasan. Tidak ada jaringan, Chat,
/// atau draf.
void explainSample(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text(SampleCopy.noAction),
        duration: Duration(seconds: 2),
        // Di atas kapsul nav.
        margin: EdgeInsets.fromLTRB(16, 0, 16, 104),
      ),
    );
}

/// Spanduk menempel di atas layar terdampak selama Mode contoh aktif.
class SampleBanner extends ConsumerWidget {
  const SampleBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(sampleModeProvider)) return const SizedBox.shrink();
    final sanctuary = SanctuaryTheme.of(context);
    final color = sanctuary.onWarningContainer;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Material(
        color: sanctuary.warningContainer,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SanctuarySpacing.md,
            vertical: SanctuarySpacing.xxs,
          ),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  SampleCopy.banner,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: color),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: color),
                  onPressed: () =>
                      ref.read(sampleModeProvider.notifier).set(false),
                  child: const Text(SampleCopy.off),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Label "Contoh"; diletakkan sebelum isi supaya dibaca lebih dulu.
class SampleTag extends StatelessWidget {
  const SampleTag({super.key});

  @override
  Widget build(BuildContext context) {
    final sanctuary = SanctuaryTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: sanctuary.warningContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SanctuarySpacing.xs,
          vertical: 2,
        ),
        child: Text(
          SampleCopy.tag,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: sanctuary.onWarningContainer,
          ),
        ),
      ),
    );
  }
}

/// Susunan kartu nyata + label "Contoh". [frosted] hanya untuk kartu
/// ringkasan (paling banyak 4 per layar).
class SampleCard extends StatelessWidget {
  const SampleCard({
    super.key,
    required this.title,
    required this.lines,
    this.frosted = false,
  });

  final String title;
  final List<String> lines;
  final bool frosted;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final content = MergeSemantics(
      child: InkWell(
        borderRadius: BorderRadius.circular(SanctuaryRadius.card),
        onTap: () => explainSample(context),
        child: Padding(
          padding: const EdgeInsets.all(SanctuarySpacing.md),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SampleTag(),
                const SizedBox(height: SanctuarySpacing.xs),
                Text(title, style: text.titleMedium),
                for (final line in lines) Text(line, style: text.bodyMedium),
              ],
            ),
          ),
        ),
      ),
    );
    return frosted ? FrostedSurface(child: content) : Card(child: content);
  }
}

/// Baris daftar contoh (solid).
class SampleRow extends StatelessWidget {
  const SampleRow(this.title, this.subtitle, {super.key});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: SanctuarySpacing.xs),
    child: SampleCard(title: title, lines: [subtitle]),
  );
}
