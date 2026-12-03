import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';

void main() {
  testWidgets('HyeraApp tampil tanpa crash', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: HyeraApp()));
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang'), findsOneWidget);
  });
}
