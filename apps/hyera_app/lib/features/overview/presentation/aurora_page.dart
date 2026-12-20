import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/aurora_shell.dart';
import '../../demo/sample_widgets.dart';

/// Kerangka layar Planner/Activity/More (tujuan akar) dan layar detail
/// (header ← + judul, tanpa nav).
class AuroraPage extends StatelessWidget {
  const AuroraPage({
    super.key,
    required this.title,
    required this.children,
    this.detail = false,
    this.onRefresh,
  });

  final String title;
  final bool detail;
  final List<Widget> children;

  /// Bila ada: tarik-untuk-muat-ulang. Konten tetap tampil selama memuat.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final refresh = onRefresh;
    Widget list = ContentWidth(
      child: ListView(
        physics: refresh == null ? null : const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          SanctuarySpacing.screen,
          SanctuarySpacing.md,
          SanctuarySpacing.screen,
          SanctuarySpacing.lg,
        ),
        children: [
          if (!detail) ...[
            Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: SanctuarySpacing.md),
          ],
          ...children,
        ],
      ),
    );
    if (refresh != null) {
      list = RefreshIndicator(onRefresh: refresh, child: list);
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: detail
          ? AppBar(leading: const DetailBackButton(), title: Text(title))
          : null,
      body: SafeArea(
        top: !detail,
        bottom: detail,
        // Spanduk Mode contoh menempel; tidak ikut bergulir.
        child: Column(
          children: [
            const SampleBanner(),
            Expanded(child: list),
          ],
        ),
      ),
    );
  }
}

/// Jarak antar kartu di layar tujuan.
const pageGap = SizedBox(height: SanctuarySpacing.sm);
