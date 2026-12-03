import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/theme/app_theme.dart';
import 'package:hyera_app/core/widgets/state_views.dart';

Widget _wrap(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.light(),
  home: Scaffold(body: child),
);

void main() {
  testWidgets('LoadingView menampilkan indikator dan label', (tester) async {
    await tester.pumpWidget(_wrap(const LoadingView()));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.bySemanticsLabel('Memuat…'), findsWidgets);
  });

  testWidgets('EmptyView menampilkan judul dan pesan', (tester) async {
    await tester.pumpWidget(
      _wrap(const EmptyView(title: 'Kosong', message: 'Belum ada data')),
    );
    expect(find.text('Kosong'), findsOneWidget);
    expect(find.text('Belum ada data'), findsOneWidget);
  });

  testWidgets('ErrorView memanggil onRetry', (tester) async {
    var retried = 0;
    await tester.pumpWidget(
      _wrap(ErrorView(message: 'Gagal', onRetry: () => retried++)),
    );
    expect(find.text('Terjadi kesalahan'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    expect(retried, 1);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('ErrorView kontras memadai di tema gelap', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ErrorView(message: 'Gagal', onRetry: () {}),
        theme: AppTheme.dark(),
      ),
    );
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  group('AsyncValueView', () {
    Widget view(AsyncValue<List<int>> v) => _wrap(
      AsyncValueView<List<int>>(
        value: v,
        isEmpty: (d) => d.isEmpty,
        empty: const EmptyView(title: 'Kosong'),
        data: (d) => Text('Data ${d.length}'),
      ),
    );

    testWidgets('loading', (tester) async {
      await tester.pumpWidget(view(const AsyncLoading()));
      expect(find.byType(LoadingView), findsOneWidget);
    });

    testWidgets('empty', (tester) async {
      await tester.pumpWidget(view(const AsyncData([])));
      expect(find.text('Kosong'), findsOneWidget);
    });

    testWidgets('error tidak menampilkan detail teknis', (tester) async {
      await tester.pumpWidget(
        view(AsyncError(Exception('SQL rahasia'), StackTrace.empty)),
      );
      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.textContaining('SQL'), findsNothing);
    });

    testWidgets('data', (tester) async {
      await tester.pumpWidget(view(const AsyncData([1, 2])));
      expect(find.text('Data 2'), findsOneWidget);
    });
  });
}
