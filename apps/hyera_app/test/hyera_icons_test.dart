import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/widgets/app_shell.dart';
import 'package:hyera_app/core/widgets/hyera_icons.dart';

void main() {
  test('semua path ikon terbaca dan berada di kanvas 24x24', () {
    for (final icon in HyeraIcons.values) {
      // Titik pada garis (bukan titik kendali busur). Toleransi 0,5 karena
      // busur ikon chat di prototype sedikit melewati tepi atas.
      final metrics = parseIconPath(icon.path).computeMetrics().toList();
      expect(metrics, isNotEmpty, reason: icon.name);
      for (final m in metrics) {
        for (var d = 0.0; d <= m.length; d += 0.25) {
          final p = m.getTangentForOffset(d)!.position;
          expect(p.dx, inInclusiveRange(-0.5, 24.5), reason: icon.name);
          expect(p.dy, inInclusiveRange(-0.5, 24.5), reason: icon.name);
        }
      }
    }
  });

  test('path relatif, H/V, dan M berpasangan mengikuti aturan SVG', () {
    expect(
      parseIconPath('M2 3 12 3v4h-10z').getBounds(),
      const Rect.fromLTRB(2, 3, 12, 7),
    );
    expect(() => parseIconPath('M0 0S1 1 2 2'), throwsFormatException);
  });

  testWidgets('menu bawah: ikon prototype, pilihan terumumkan, ketuk jalan', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final taps = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: SanctuaryNavBar(
            selectedIndex: 1,
            onSelect: taps.add,
          ),
        ),
      ),
    );
    final icons = tester
        .widgetList<HyeraIcon>(find.byType(HyeraIcon))
        .map((w) => w.icon);
    expect(icons, [HyeraIcons.home, HyeraIcons.chat, HyeraIcons.settings]);
    expect(
      tester.getSemantics(find.text('Chat')),
      isSemantics(label: 'Chat', isButton: true, isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('Beranda')),
      isSemantics(label: 'Beranda', isButton: true, isSelected: false),
    );
    await tester.tap(find.text('Pengaturan'));
    expect(taps, [2]);
    semantics.dispose();
  });
}
