// app-v0.3.2 V2: pembuka Pengaturan HP lewat channel `id.my.hyera/share`
// dengan channel tiruan (sisi Kotlin diuji di perangkat, Fase 4).
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/features/chat/voice/voice_recorder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('id.my.hyera/share');

  void handler(Future<Object?>? Function(MethodCall) h) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, h);

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  test(
    'true dari Kotlin → true; metode yang dipanggil openAppSettings',
    () async {
      final calls = <String>[];
      handler((c) async {
        calls.add(c.method);
        return true;
      });
      expect(await ChannelAppSettingsOpener().open(), isTrue);
      expect(calls, ['openAppSettings']);
    },
  );

  test('false dari Kotlin (intent gagal) → false', () async {
    handler((c) async => false);
    expect(await ChannelAppSettingsOpener().open(), isFalse);
  });

  test('sisi native tidak ada (MissingPluginException) → false', () async {
    handler((c) async => throw MissingPluginException());
    expect(await ChannelAppSettingsOpener().open(), isFalse);
  });

  test('PlatformException → false, tidak melempar', () async {
    handler((c) async => throw PlatformException(code: 'x'));
    expect(await ChannelAppSettingsOpener().open(), isFalse);
  });
}
