import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/backend/mock_hyera_repository.dart';
import 'package:hyera_app/core/widgets/hyera_icons.dart';
import 'package:hyera_app/core/widgets/nav_keys.dart';
import 'package:hyera_app/features/chat/presentation/chat_widgets.dart';

import 'helpers/icons.dart';
import 'helpers/navigation.dart';
import 'helpers/test_overrides.dart';

Future<TestBackend> _openChat(WidgetTester tester) async {
  final backend = TestBackend();
  await tester.runAsync(backend.signIn);
  await tester.pumpWidget(
    ProviderScope(overrides: backend.overrides, child: const HyeraApp()),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(NavKeys.chat));
  await tester.pumpAndSettle();
  return backend;
}

void main() {
  testWidgets('kirim pesan mock sampai balasan tampil', (tester) async {
    await _openChat(tester);
    expect(find.text('Belum ada pesan'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Tampilkan task hari ini');
    await tester.pump();
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();

    expect(find.text('Tampilkan task hari ini'), findsOneWidget);
    expect(find.textContaining('balasan demo'), findsOneWidget);
    // app-v0.2.0 R1: pesan sukses tanpa label status (dulu "Selesai").
    for (final label in [
      ChatCopy.statusSending,
      ChatCopy.statusAccepted,
      ChatCopy.statusRunning,
      ChatCopy.statusSendFailed,
    ]) {
      expect(find.text(label), findsNothing);
    }
  });

  testWidgets('tombol Kirim nonaktif untuk teks kosong', (tester) async {
    await _openChat(tester);
    final button = tester.widget<IconButton>(
      find.ancestor(
        of: findHyeraIcon(HyeraIcons.send),
        matching: find.byType(IconButton),
      ),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('jaringan gagal → pesan error aman + Kirim ulang', (
    tester,
  ) async {
    final backend = await _openChat(tester);
    backend.scenario = MockScenario.networkError;

    await tester.enterText(find.byType(TextField), 'Halo');
    await tester.pump();
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();

    // app-v0.2.0 D1/D2: "Gagal terkirim" + penjelas tanpa koneksi.
    expect(find.text(ChatCopy.statusSendFailed), findsOneWidget);
    expect(
      find.text('${ChatCopy.sendFailedOffline} ${ChatCopy.sendFailedExplain}'),
      findsOneWidget,
    );
    expect(find.text('Halo'), findsOneWidget);

    backend.scenario = MockScenario.normal;
    await tester.tap(find.text('Kirim ulang'));
    await tester.pumpAndSettle();
    expect(find.textContaining('balasan demo'), findsOneWidget);
    expect(find.text(ChatCopy.statusSendFailed), findsNothing);
    expect(find.text('Kirim ulang'), findsNothing);
    expect(backend.repo.storedMessageCount, 1);
  });

  testWidgets('Pengaturan menampilkan versi kontrak dari mock', (tester) async {
    final backend = TestBackend();
    await tester.runAsync(backend.signIn);
    await tester.pumpWidget(
      ProviderScope(overrides: backend.overrides, child: const HyeraApp()),
    );
    await tester.pumpAndSettle();
    await goTo(tester, NavTarget.settings);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Kontrak API'), 200);
    expect(find.text('Kontrak API'), findsOneWidget);
    expect(find.text('v1'), findsOneWidget);
  });

  testWidgets('Home: respons rusak → error aman + coba lagi', (tester) async {
    // Kartu status Home ada di bawah kartu dan kotak tulis (susunan v2.0).
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final backend = TestBackend();
    await tester.runAsync(backend.signIn);
    backend.scenario = MockScenario.malformedResponse;
    await tester.pumpWidget(
      ProviderScope(overrides: backend.overrides, child: const HyeraApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Status layanan belum bisa dimuat.'), findsOneWidget);

    backend.scenario = MockScenario.normal;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Terhubung ke HYERA'), findsOneWidget);
  });
}
