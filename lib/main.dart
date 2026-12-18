import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/biometric/device_biometrics.dart';
import 'core/constants/app_config.dart';
import 'core/network/api_client.dart';
import 'core/storage/token_store.dart';
import 'data/api/api_repositories.dart';
import 'data/auth_repository.dart';
import 'data/mock/mock_store.dart';
import 'state/account_controller.dart';
import 'state/auth_controller.dart';
import 'state/gmail_controller.dart';
import 'state/intel_controller.dart';
import 'state/scan_controller.dart';
import 'state/settings_controller.dart';
import 'state/admin_content_controller.dart';
import 'state/tips_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.assertSafeApiBaseUrl();
  debugPrint('Cyber Sense API ${AppConfig.apiBaseUrl} mock=${AppConfig.useMock}');
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsController(prefs);
  final persistent = SecureTokenStore(preferences: prefs);
  final memory = MemoryTokenStore();
  final active = ActiveTokenStore(persistent);

  final AuthRepository authRepository;
  final AccountRepository accountRepository;
  ApiClient? api;
  if (AppConfig.useMock) {
    final store = MockStore(prefs);
    await store.load();
    authRepository = MockAuthRepository(store);
    accountRepository = MockAccountRepository(store);
  } else {
    api = ApiClient(active);
    authRepository = ApiAuthRepository(api);
    accountRepository = ApiAccountRepository(api);
  }

  final auth = AuthController(
    repository: authRepository,
    persistent: persistent,
    memory: memory,
    active: active,
    settings: settings,
    biometrics: DeviceBiometricAuth(),
  );
  api?.onSessionExpired = auth.forceLogout;
  api?.onGuestExpired = auth.clearGuestLocal;
  api?.readGuestToken = () => auth.guestToken;
  final account = AccountController(repository: accountRepository, auth: auth);
  final scans = ScanController(prefs, auth, api: api);
  final intel = IntelController(api);
  final tips = TipsController(api);
  final adminContent = AdminContentController(api);
  final gmail = GmailController(api);
  await auth.restore();

  runApp(CyberSenseApp(
    settings: settings,
    auth: auth,
    account: account,
    scans: scans,
    intel: intel,
    tips: tips,
    adminContent: adminContent,
    gmail: gmail,
  ));
}
