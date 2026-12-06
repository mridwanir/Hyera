import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';

import 'helpers/test_overrides.dart';

void main() {
  testWidgets('HyeraApp tampil tanpa crash', (tester) async {
    final backend = TestBackend();
    await tester.runAsync(backend.signIn);
    await tester.pumpWidget(
      ProviderScope(overrides: backend.overrides, child: const HyeraApp()),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Selamat '), findsOneWidget);
  });
}
