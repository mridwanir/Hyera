import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/config/app_config.dart';

void main() {
  test('default base URL adalah localhost untuk mock', () {
    final config = AppConfig.fromEnvironment();
    expect(config.apiBaseUrl, 'http://localhost');
    expect(config.isMockDefault, isTrue);
  });

  test('base URL non-default tidak dianggap mock', () {
    const config = AppConfig(apiBaseUrl: 'https://staging.example.test');
    expect(config.isMockDefault, isFalse);
  });
}
