class AppConfig {
  AppConfig._();

  static const useMock = bool.fromEnvironment('USE_MOCK', defaultValue: true);
  /// Public VPS hostname. This is a DNS name, not a TCP port.
  static const vpsApiHost = 'backend.cybersense.tech';

  /// Origin used only when [vpsApiHost] does not resolve yet.
  static const vpsOriginIp = '77.216.130.51';

  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://$vpsApiHost/api/v1',
  );

  static const demoUserEmail = 'user@cybersense.app';
  static const demoAdminEmail = 'admin@cybersense.app';
  static const demoUserPassword = 'User#2026';
  static const demoAdminPassword = 'Admin#2026';
  static const appVersion = '1.0.0';

  /// Local / emulator hosts may use HTTP. Any other live API host must be HTTPS.
  static const _localHttpHosts = {'127.0.0.1', 'localhost', '10.0.2.2', '::1'};

  static bool isLocalApiHost(String host) => _localHttpHosts.contains(host);

  /// Validates [url]. Non-local hosts must use HTTPS (Phase 15).
  static void validateApiBaseUrl(String url) {
    final parsed = Uri.tryParse(url);
    if (parsed == null || parsed.host.isEmpty) {
      throw StateError('API_BASE_URL is not a valid URL');
    }
    if (isLocalApiHost(parsed.host)) {
      if (parsed.scheme != 'http' && parsed.scheme != 'https') {
        throw StateError('Local API_BASE_URL must use http or https');
      }
      return;
    }
    if (parsed.scheme != 'https') {
      throw StateError(
        'Production API_BASE_URL must use HTTPS (got ${parsed.scheme}://${parsed.host})',
      );
    }
  }

  /// Call at startup when [useMock] is false (Phase 15).
  static void assertSafeApiBaseUrl({String? url}) {
    if (useMock) {
      return;
    }
    validateApiBaseUrl(url ?? apiBaseUrl);
  }
}
