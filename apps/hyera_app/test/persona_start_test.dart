import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/theme/app_theme.dart';
import 'package:hyera_app/core/widgets/hyera_icons.dart';
import 'package:hyera_app/core/widgets/hyera_persona.dart';
import 'package:hyera_app/core/widgets/sanctuary_background.dart';
import 'package:hyera_app/features/start/presentation/start_screen.dart';

import 'helpers/icons.dart';

/// Bundle yang selalu gagal memuat aset (untuk menguji fallback).
class _FailingBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) {
    // Manifest tetap tersedia; hanya berkas gambarnya yang gagal dimuat.
    if (key.startsWith('AssetManifest')) return rootBundle.load(key);
    return Future<ByteData>.error(FlutterError('aset tidak ada: $key'));
  }
}

Widget _wrap(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.light(),
  home: Scaffold(body: child),
);

void main() {
  test('neutral.png runtime sama dengan aset asli paket desain', () {
    final f = File('assets/persona/png/neutral.png');
    expect(f.existsSync(), isTrue);
    // Hash SHA-256 diverifikasi di docs/app/app-design-v1.0-progress.md;
    // ukuran byte di sini mencegah penimpaan tak sengaja.
    expect(f.lengthSync(), 223273);
  });

  testWidgets(
    'HyeraPersona.hero memakai aset asli, contain, tanpa transformasi',
    (tester) async {
      await tester.pumpWidget(_wrap(const Center(child: HyeraPersona.hero())));
      await tester.pump();
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.fit, BoxFit.contain);
      expect(image.color, isNull);
      expect(image.colorBlendMode, isNull);
      expect(image.width, inInclusiveRange(160, 220));
      expect((image.image as ResizeImage).imageProvider, isA<AssetImage>());
      final asset = (image.image as ResizeImage).imageProvider as AssetImage;
      expect(asset.assetName, HyeraPersona.neutralAsset);
      // Tidak ada Transform (mirror/rotate) di atas gambar persona.
      expect(
        find.descendant(
          of: find.byType(HyeraPersona),
          matching: find.byType(Transform),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'persona dekoratif tidak masuk semantics; berlabel bila diminta',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_wrap(const Center(child: HyeraPersona.hero())));
      await tester.pump();
      expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
      await tester.pumpWidget(
        _wrap(const Center(child: HyeraPersona.avatar(semanticLabel: 'HYERA'))),
      );
      await tester.pump();
      expect(find.bySemanticsLabel('HYERA'), findsOneWidget);
      handle.dispose();
    },
  );

  testWidgets('ukuran avatar sesuai token', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const Column(
          children: [HyeraPersona.avatar(), HyeraPersona.chatAvatar()],
        ),
      ),
    );
    final sizes = tester
        .widgetList<Image>(find.byType(Image))
        .map((i) => i.width)
        .toList();
    expect(sizes, [40, 32]);
  });

  testWidgets('aset gagal dimuat → fallback ikon, tidak crash', (tester) async {
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _FailingBundle(),
        child: _wrap(const Center(child: HyeraPersona.hero())),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(findHyeraIcon(HyeraIcons.spark), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'StartScreen: wordmark + label, tanpa timer buatan (light & dark)',
    (tester) async {
      for (final theme in [AppTheme.light(), AppTheme.dark()]) {
        await tester.pumpWidget(
          MaterialApp(theme: theme, home: const StartScreen()),
        );
        await tester.pump();
        expect(find.text('HYERA'), findsOneWidget);
        expect(find.text('Memeriksa sesi…'), findsOneWidget);
        expect(find.byType(HyeraPersona), findsOneWidget);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
    },
  );

  testWidgets('StartScreen aman di layar kecil dan text scale 2.0', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: const StartScreen(),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SanctuaryBackground tanpa BackdropFilter dan tanpa animasi', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const SanctuaryBackground(child: SizedBox.expand())),
    );
    expect(find.byType(BackdropFilter), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
