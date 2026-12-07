import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/app/app.dart';
import 'package:hyera_app/core/backend/repository_providers.dart';
import 'package:hyera_app/core/config/app_config.dart';

void main() {
  group('AppConfig', () {
    test('tanpa HYERA_API_BASE_URL → mock, tanpa jaringan', () {
      final config = AppConfig.fromEnvironment();
      expect(config.repositoryMode, RepositoryMode.mock);
      expect(config.isValid, isTrue);
    });

    test('https host valid → server, origin dinormalisasi', () {
      final config = AppConfig.parse('https://gw.example.test/');
      expect(config.repositoryMode, RepositoryMode.server);
      expect(config.isValid, isTrue);
      expect(config.apiBaseUrl, 'https://gw.example.test');
    });

    test('http:// untuk server ditolak dengan pesan jelas', () {
      final config = AppConfig.parse('http://gw.example.test');
      expect(config.isValid, isFalse);
      expect(config.configError, contains('wajib HTTPS'));
      expect(config.apiBaseUrl, isEmpty);
    });

    for (final bad in [
      'gw.example.test',
      'https://',
      'https://user:pw@gw.example.test',
      'https://gw.example.test/api',
      'https://gw.example.test?x=1',
      'ftp://gw.example.test',
    ]) {
      test('ditolak: $bad', () {
        expect(AppConfig.parse(bad).isValid, isFalse);
      });
    }
  });

  group('konfigurasi Android (APP-G01)', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final nsc = File(
      'android/app/src/main/res/xml/network_security_config.xml',
    ).readAsStringSync();

    test('izin INTERNET dan network security config terpasang', () {
      expect(manifest, contains('android.permission.INTERNET'));
      expect(
        manifest,
        contains(
          'android:networkSecurityConfig="@xml/network_security_config"',
        ),
      );
      expect(manifest, isNot(contains('usesCleartextTraffic="true"')));
    });

    test('cleartext dilarang, hanya CA sistem, tanpa debug-overrides', () {
      expect(nsc, contains('cleartextTrafficPermitted="false"'));
      expect(nsc, isNot(contains('cleartextTrafficPermitted="true"')));
      expect(nsc, contains('<certificates src="system" />'));
      expect(nsc, isNot(contains('src="user"')));
      expect(nsc, isNot(contains('<debug-overrides')));
    });
  });

  testWidgets('config http:// → layar error, aplikasi tidak berjalan', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            AppConfig.parse('http://gw.example.test'),
          ),
        ],
        child: const HyeraApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Konfigurasi build tidak valid'), findsOneWidget);
    expect(find.textContaining('wajib HTTPS'), findsOneWidget);
    expect(find.textContaining('Selamat '), findsNothing);
  });

  test('F-APP-22: appVersion sama dengan versi rilis di pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final m = RegExp(
      r'^version:\s*(\d+\.\d+\.\d+)\+\d+\s*$',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(m, isNotNull, reason: 'pubspec.yaml harus punya version x.y.z+n');
    expect(AppConfig.appVersion, 'app-v${m!.group(1)}');
  });
}
