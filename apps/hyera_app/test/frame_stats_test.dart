import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/diagnostics/frame_stats.dart';

void main() {
  test('mati secara bawaan', () => expect(frameStatsEnabled, isFalse));

  test('frame lewat bila UI atau raster di atas 8,3 ms', () {
    final s = FrameSummary.of([(2, 3), (9, 3), (2, 12), (8.3, 8.3)]);
    expect(s.count, 4);
    expect(s.over, 2);
    expect(s.uiP90, 9);
    expect(s.rasterP90, 12);
  });

  testWidgets('kotak tampil di atas isi dan bisa direset', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: FrameStatsOverlay(child: Text('isi'))),
    );
    expect(find.text('isi'), findsOneWidget);
    await tester.tap(find.textContaining('lewat 8,3 ms: 0/0'));
    await tester.pump();
    expect(find.textContaining('lewat 8,3 ms'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
