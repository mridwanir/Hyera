// Golden sintetis chat app-v0.2.2 (D7, VQA-42–44/53): chip halaman/bagian,
// nama panjang dan mirip id, "+N lainnya", serta catatan partial dengan dan
// tanpa chip. Font uji Ahem. Regenerasi hanya untuk perubahan visual yang
// disengaja:
// `flutter test --update-goldens test/golden_chat_v022_test.dart`.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/seeded_chat.dart';

void main() {
  for (final b in Brightness.values) {
    testWidgets('golden chat_sources ${b.name}', (tester) async {
      tester.view.physicalSize = const Size(720, 2400);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.platformBrightnessTestValue = b;
      addTearDown(() async {
        tester.view.reset();
        tester.platformDispatcher.clearPlatformBrightnessTestValue();
      });
      await openSeededChat(tester, [
        answered(
          1,
          'Target 120 kegiatan [Laporan Kegiatan Tahunan Yayasan Contoh '
          '2026.pdf, hlm. 12]. Arsip [1AbCdEfGhIjKlMnOpQrStUv, hlm. 3].',
        ),
        answered(
          2,
          'Ringkasan: A [Panduan Contoh.pdf, hlm. 1], B [Catatan Rapat '
          'Contoh.md, bagian 2], C [Brain Dump, bagian 2], D [Memo Contoh.txt, '
          'bagian 1].',
          partial: true,
        ),
        answered(3, 'Iuran bulanan Rp50.000.', partial: true),
      ]);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/chat_sources_${b.name}.png'),
      );
    });
  }
}
