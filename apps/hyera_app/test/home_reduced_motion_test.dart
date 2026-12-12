// F-APP-26: kartu status Beranda dengan reduced motion tidak boleh melempar
// assertion `AnimatedSize` berdurasi 0.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';

import 'helpers/test_overrides.dart';

void main() {
  testWidgets('Beranda dengan reduced motion: tanpa assertion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final backend = TestBackend();
    await tester.runAsync(backend.signIn);
    await tester.pumpWidget(
      ProviderScope(overrides: backend.overrides, child: const HyeraApp()),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Terhubung ke HYERA'), findsOneWidget);
    expect(find.byType(AnimatedSize), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
