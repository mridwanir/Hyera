import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/main.dart';

void main() {
  testWidgets('HyeraApp tampil tanpa crash', (tester) async {
    await tester.pumpWidget(const HyeraApp());
    expect(find.text('HYERA'), findsOneWidget);
  });
}
