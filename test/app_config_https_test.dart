import 'package:cyber_sense/core/constants/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('local hosts may use HTTP', () {
    expect(
      () => AppConfig.validateApiBaseUrl('http://127.0.0.1:8000/api/v1'),
      returnsNormally,
    );
    expect(
      () => AppConfig.validateApiBaseUrl('http://localhost:8000/api/v1'),
      returnsNormally,
    );
    expect(
      () => AppConfig.validateApiBaseUrl('http://10.0.2.2:8000/api/v1'),
      returnsNormally,
    );
    expect(
      () => AppConfig.validateApiBaseUrl('http://[::1]:8000/api/v1'),
      returnsNormally,
    );
  });

  test('non-local HTTP is rejected', () {
    expect(
      () => AppConfig.validateApiBaseUrl('http://api.example.com/api/v1'),
      throwsA(isA<StateError>()),
    );
  });

  test('non-local HTTPS is accepted', () {
    expect(
      () => AppConfig.validateApiBaseUrl('https://api.example.com/api/v1'),
      returnsNormally,
    );
    expect(
      () => AppConfig.validateApiBaseUrl('https://backend.cybersense.tech/api/v1'),
      returnsNormally,
    );
  });

  test('VPS host must not use HTTP', () {
    expect(
      () => AppConfig.validateApiBaseUrl('http://backend.cybersense.tech/api/v1'),
      throwsA(isA<StateError>()),
    );
  });

  test('assertSafeApiBaseUrl skips when USE_MOCK default is true', () {
    expect(() => AppConfig.assertSafeApiBaseUrl(url: 'http://api.example.com/api/v1'), returnsNormally);
  });
}
