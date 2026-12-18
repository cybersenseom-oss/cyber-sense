import 'package:cyber_sense/core/biometric/biometric_auth.dart';
import 'package:cyber_sense/core/biometric/biometric_policy.dart';
import 'package:cyber_sense/core/localization/generated/app_localizations.dart';
import 'package:cyber_sense/core/network/api_exception.dart';
import 'package:cyber_sense/core/storage/token_store.dart';
import 'package:cyber_sense/core/utils/messages.dart';
import 'package:cyber_sense/data/auth_repository.dart';
import 'package:cyber_sense/data/models.dart';
import 'package:cyber_sense/state/auth_controller.dart';
import 'package:cyber_sense/state/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('strong biometrics are accepted and weak-only devices are not', () {
    expect(readinessFor(deviceSupported: false, canCheck: true, enrolled: const [ReportedBiometric.face]), BiometricReadiness.unsupported);
    expect(readinessFor(deviceSupported: true, canCheck: false, enrolled: const []), BiometricReadiness.notEnrolled);
    expect(readinessFor(deviceSupported: true, canCheck: true, enrolled: const [ReportedBiometric.weak]), BiometricReadiness.unsupported);
    expect(readinessFor(deviceSupported: true, canCheck: true, enrolled: const [ReportedBiometric.face]), BiometricReadiness.ready);
    expect(readinessFor(deviceSupported: true, canCheck: true, enrolled: const [ReportedBiometric.strong]), BiometricReadiness.ready);
    expect(kindFor(const [ReportedBiometric.face, ReportedBiometric.fingerprint]), BiometricKind.face);
    expect(kindFor(const [ReportedBiometric.fingerprint]), BiometricKind.fingerprint);
    expect(kindFor(const [ReportedBiometric.strong]), BiometricKind.fingerprint);
  });

  testWidgets('user-facing biometric messages stay non-technical', (tester) async {
    late S strings;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      home: Builder(builder: (context) {
        strings = S.of(context);
        return const SizedBox.shrink();
      }),
    ));
    expect(messageFor(strings, const ApiException(code: 'BIOMETRIC_FAILED')), 'Biometric authentication failed. Please try again.');
    expect(messageFor(strings, const ApiException(code: 'BIOMETRIC_CANCELLED')), 'Authentication was cancelled.');
    expect(messageFor(strings, const ApiException(code: 'BIOMETRIC_UNAVAILABLE')), 'Biometric authentication is not available on this device.');
    expect(messageFor(strings, const ApiException(code: 'SESSION_EXPIRED')), 'Your session has expired. Please sign in again.');
    expect(messageFor(strings, const ApiException(code: 'BIOMETRIC_FAILED')), isNot(contains('Exception')));
  });

  test('biometric login is disabled until the user turns it on', () async {
    final harness = await _harness();
    expect(harness.auth.biometricEnabled, isFalse);
    expect(harness.auth.biometricLoginOffered, isFalse);
    expect(harness.gate.secret, isNull);
    expect(harness.repo.biometricLogins, 0);
  });

  test('face authentication signs in only after the server accepts the session', () async {
    final harness = await _ready(BiometricKind.face);
    await harness.auth.signInWithBiometric(reason: 'sign in', cancelLabel: 'Cancel');
    expect(harness.auth.user?.email, 'user@example.com');
    expect(harness.auth.accessToken, isNotNull);
    expect(await harness.memory.readRefresh(), 'interactive-refresh');
    expect(await harness.memory.readRefresh(), isNot('vault-secret'));
    expect(await harness.persistent.readRefresh(), isNull);
    expect(harness.gate.secret, 'vault-secret');
    expect(harness.repo.biometricLogins, 1);
    expect(harness.auth.biometricKind, BiometricKind.face);
  });

  test('fingerprint authentication signs in only after the server accepts the session', () async {
    final harness = await _ready(BiometricKind.fingerprint);
    await harness.auth.signInWithBiometric(reason: 'sign in', cancelLabel: 'Cancel');
    expect(harness.auth.user, isNotNull);
    expect(harness.auth.biometricKind, BiometricKind.fingerprint);
    expect(harness.gate.secret, 'vault-secret');
    expect(await harness.memory.readRefresh(), isNot(harness.gate.secret));
  });

  test('a failed biometric prompt does not open the app', () async {
    final harness = await _ready(BiometricKind.face);
    harness.gate.promptCode = 'BIOMETRIC_FAILED';
    await expectLater(
      harness.auth.signInWithBiometric(reason: 'sign in', cancelLabel: 'Cancel'),
      throwsA(isA<ApiException>().having((error) => error.code, 'code', 'BIOMETRIC_FAILED')),
    );
    expect(harness.auth.user, isNull);
    expect(harness.repo.biometricLogins, 0);
    expect(harness.gate.secret, 'vault-secret');
  });

  test('cancelling the prompt leaves the user on the login screen', () async {
    final harness = await _ready(BiometricKind.fingerprint);
    harness.gate.promptCode = 'BIOMETRIC_CANCELLED';
    await expectLater(
      harness.auth.signInWithBiometric(reason: 'sign in', cancelLabel: 'Cancel'),
      throwsA(isA<ApiException>().having((error) => error.code, 'code', 'BIOMETRIC_CANCELLED')),
    );
    expect(harness.auth.user, isNull);
    expect(harness.auth.biometricEnabled, isTrue);
  });

  test('an unsupported device cannot enable biometric login', () async {
    final harness = await _harness();
    harness.auth.accessToken = 'access';
    harness.gate.ready = BiometricReadiness.unsupported;
    await expectLater(
      harness.auth.enableBiometric(reason: 'enable', cancelLabel: 'Cancel'),
      throwsA(isA<ApiException>().having((error) => error.code, 'code', 'BIOMETRIC_UNAVAILABLE')),
    );
    expect(harness.repo.enables, 0);
    expect(harness.auth.biometricLoginOffered, isFalse);
  });

  test('a device with no enrolled biometrics cannot enable biometric login', () async {
    final harness = await _harness();
    harness.auth.accessToken = 'access';
    harness.gate.ready = BiometricReadiness.notEnrolled;
    await expectLater(
      harness.auth.enableBiometric(reason: 'enable', cancelLabel: 'Cancel'),
      throwsA(isA<ApiException>().having((error) => error.code, 'code', 'BIOMETRIC_NOT_ENROLLED')),
    );
    expect(harness.repo.enables, 0);
    expect(harness.gate.secret, isNull);
  });

  test('an expired or revoked biometric session requires password sign-in', () async {
    final harness = await _ready(BiometricKind.face);
    harness.repo.biometricError = 'SESSION_EXPIRED';
    await expectLater(
      harness.auth.signInWithBiometric(reason: 'sign in', cancelLabel: 'Cancel'),
      throwsA(isA<ApiException>().having((error) => error.code, 'code', 'SESSION_EXPIRED')),
    );
    expect(harness.auth.user, isNull);
    expect(harness.auth.biometricEnabled, isFalse);
    expect(harness.gate.secret, isNull);
  });

  test('a revoked interactive session logs out without deleting the biometric credential', () async {
    final harness = await _ready(BiometricKind.face);
    await harness.auth.signInWithBiometric(reason: 'sign in', cancelLabel: 'Cancel');
    await harness.auth.forceLogout();
    expect(harness.auth.user, isNull);
    expect(await harness.memory.readAccess(), isNull);
    expect(await harness.memory.readRefresh(), isNull);
    expect(harness.gate.secret, 'vault-secret');
    expect(harness.auth.biometricEnabled, isTrue);
  });

  test('logout revokes only the current session and keeps the biometric credential gated', () async {
    final harness = await _ready(BiometricKind.face);
    await harness.auth.signInWithBiometric(reason: 'sign in', cancelLabel: 'Cancel');
    await harness.auth.logout();
    expect(harness.repo.logouts, 1);
    expect(harness.repo.disabledSessions, isEmpty);
    expect(harness.auth.accessToken, isNull);
    expect(await harness.memory.readRefresh(), isNull);
    expect(harness.gate.secret, 'vault-secret');
    expect(harness.gate.on, isTrue);
  });

  test('a biometric enrollment change removes the local credential', () async {
    final harness = await _ready(BiometricKind.fingerprint);
    harness.gate.promptCode = 'BIOMETRIC_ENROLLMENT_CHANGED';
    await expectLater(
      harness.auth.signInWithBiometric(reason: 'sign in', cancelLabel: 'Cancel'),
      throwsA(isA<ApiException>().having((error) => error.code, 'code', 'BIOMETRIC_ENROLLMENT_CHANGED')),
    );
    expect(harness.auth.user, isNull);
    expect(harness.gate.secret, isNull);
    expect(harness.gate.on, isFalse);
  });

  test('password login still starts the existing OTP challenge', () async {
    final harness = await _ready(BiometricKind.face);
    final challenge = await harness.auth.login(email: 'user@example.com', password: 'User#2026', rememberMe: false);
    expect(challenge.purpose, 'login');
    expect(harness.repo.passwordLogins, 1);
    expect(harness.repo.biometricLogins, 0);
    expect(harness.gate.secret, 'vault-secret');
    expect(harness.auth.user, isNull);
  });

  test('WhatsApp OTP verification still signs the user in', () async {
    final harness = await _harness();
    await harness.auth.login(email: 'user@example.com', password: 'User#2026', rememberMe: true);
    await harness.auth.verifyOtp('123456');
    expect(harness.repo.otpVerifies, 1);
    expect(harness.auth.user?.email, 'user@example.com');
    expect(await harness.persistent.readRefresh(), 'otp-refresh');
    expect(harness.gate.secret, isNull);
  });

  test('account lockout still blocks sign-in', () async {
    final harness = await _ready(BiometricKind.face);
    harness.repo.passwordError = 'ACCOUNT_LOCKED';
    await expectLater(
      harness.auth.login(email: 'user@example.com', password: 'wrong', rememberMe: false),
      throwsA(isA<ApiException>().having((error) => error.code, 'code', 'ACCOUNT_LOCKED')),
    );
    harness.repo.biometricError = 'ACCOUNT_LOCKED';
    await expectLater(
      harness.auth.signInWithBiometric(reason: 'sign in', cancelLabel: 'Cancel'),
      throwsA(isA<ApiException>().having((error) => error.code, 'code', 'ACCOUNT_LOCKED')),
    );
    expect(harness.auth.user, isNull);
    expect(harness.gate.secret, 'vault-secret');
    expect(harness.auth.biometricEnabled, isTrue);
  });

  test('changing the password removes the biometric credential', () async {
    final harness = await _ready(BiometricKind.face);
    harness.auth.accessToken = 'access';
    await harness.auth.changePassword(currentPassword: 'User#2026', newPassword: 'Next#2026');
    expect(harness.gate.secret, isNull);
    expect(harness.gate.on, isFalse);
  });

  test('enabling biometric login stores the secret only after a successful prompt', () async {
    final harness = await _harness();
    harness.auth.accessToken = 'access';
    harness.gate.ready = BiometricReadiness.ready;
    harness.gate.biometricKind = BiometricKind.face;
    await harness.auth.enableBiometric(reason: 'enable', cancelLabel: 'Cancel');
    expect(harness.gate.confirms, 1);
    expect(harness.gate.secret, 'issued-refresh');
    expect(harness.gate.on, isTrue);
    expect(await harness.memory.readRefresh(), isNull);
    expect(await harness.persistent.readRefresh(), isNull);
    expect(harness.auth.biometricEnabled, isTrue);
  });
}

class _Harness {
  _Harness(this.auth, this.repo, this.gate, this.memory, this.persistent);

  final AuthController auth;
  final _Repo repo;
  final _Gate gate;
  final MemoryTokenStore memory;
  final SecureTokenStore persistent;
}

Future<_Harness> _harness() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final memory = MemoryTokenStore();
  final persistent = SecureTokenStore(vault: MemorySecureVault(), preferences: prefs);
  final repo = _Repo();
  final gate = _Gate();
  final auth = AuthController(
    repository: repo,
    persistent: persistent,
    memory: memory,
    active: ActiveTokenStore(persistent),
    settings: SettingsController(prefs),
    biometrics: gate,
  );
  await auth.restore();
  return _Harness(auth, repo, gate, memory, persistent);
}

Future<_Harness> _ready(BiometricKind kind) async {
  final harness = await _harness();
  harness.gate
    ..on = true
    ..ready = BiometricReadiness.ready
    ..biometricKind = kind
    ..secret = 'vault-secret'
    ..session = 'bio-session';
  await harness.auth.refreshBiometricStatus();
  return harness;
}

UserProfile _user() {
  return UserProfile(
    id: 'user-1',
    fullName: 'Bio User',
    email: 'user@example.com',
    countryCode: '+968',
    phoneNational: '70000000',
    phoneE164: '+96870000000',
    role: 'user',
    isActive: true,
    isBanned: false,
    isVerified: true,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

class _Gate implements BiometricAuth {
  BiometricReadiness ready = BiometricReadiness.unsupported;
  BiometricKind biometricKind = BiometricKind.none;
  bool on = false;
  String? secret;
  String? session;
  String? promptCode;
  int confirms = 0;

  @override
  Future<bool> get enabled async => on;

  @override
  Future<BiometricKind> kind() async => biometricKind;

  @override
  Future<BiometricKind> savedKind() async => biometricKind;

  @override
  Future<BiometricReadiness> readiness() async => ready;

  @override
  Future<String?> get sessionId async => session;

  @override
  Future<void> confirm({required String reason, required String cancelLabel}) async {
    confirms += 1;
    if (promptCode != null) throw BiometricPromptException(promptCode!);
  }

  @override
  Future<void> protect(String value, {required String reason, required String cancelLabel}) async {
    if (promptCode != null) throw BiometricPromptException(promptCode!);
    secret = value;
  }

  @override
  Future<String> reveal({required String reason, required String cancelLabel}) async {
    if (promptCode != null) throw BiometricPromptException(promptCode!);
    final value = secret;
    if (value == null || value.isEmpty) throw const BiometricPromptException('BIOMETRIC_ENROLLMENT_CHANGED');
    return value;
  }

  @override
  Future<void> deleteSecret() async {
    secret = null;
  }

  @override
  Future<void> remember({required String sessionId, required BiometricKind kind}) async {
    on = true;
    session = sessionId;
    biometricKind = kind;
  }

  @override
  Future<void> forget() async {
    on = false;
    session = null;
  }
}

class _Repo implements AuthRepository {
  int biometricLogins = 0;
  int passwordLogins = 0;
  int otpVerifies = 0;
  int logouts = 0;
  int enables = 0;
  String? biometricError;
  String? passwordError;
  final disabledSessions = <String>[];

  @override
  Future<BiometricEnrollment> enableBiometric({required String accessToken, required String deviceName}) async {
    enables += 1;
    return const BiometricEnrollment(refreshToken: 'issued-refresh', sessionId: 'bio-session');
  }

  @override
  Future<AuthResult> biometricLogin({required String refreshToken, required String deviceName}) async {
    biometricLogins += 1;
    if (refreshToken == 'vault-secret' && biometricError != null) throw ApiException(code: biometricError!);
    if (biometricError != null) throw ApiException(code: biometricError!);
    return AuthResult(accessToken: 'access-token', refreshToken: 'interactive-refresh', user: _user());
  }

  @override
  Future<void> disableBiometric({required String accessToken, required String sessionId}) async {
    disabledSessions.add(sessionId);
  }

  @override
  Future<OtpChallenge> login({required String email, required String password, required String deviceName}) async {
    passwordLogins += 1;
    if (passwordError != null) throw ApiException(code: passwordError!);
    return const OtpChallenge(id: 'challenge-1', maskedPhone: '+968••••0000', purpose: 'login', expiresIn: 60, resendIn: 0);
  }

  @override
  Future<AuthResult> verifyOtp({required String challengeId, required String code, required String deviceName}) async {
    otpVerifies += 1;
    return AuthResult(accessToken: 'otp-access', refreshToken: 'otp-refresh', user: _user());
  }

  @override
  Future<void> logout(String accessToken) async {
    logouts += 1;
  }

  @override
  Future<void> changePassword({required String accessToken, required String currentPassword, required String newPassword}) async {}

  @override
  Future<void> resetPassword({required String resetToken, required String newPassword}) async {}

  @override
  Future<OtpChallenge> register({
    required String fullName,
    required String email,
    required String countryCode,
    required String phone,
    required String password,
    required String deviceName,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<OtpChallenge> resendOtp(String challengeId) => throw UnimplementedError();

  @override
  Future<OtpChallenge> otpStatus(String challengeId) => throw UnimplementedError();

  @override
  Future<OtpChallenge> forgotPassword({required String countryCode, required String phone, required String deviceName}) => throw UnimplementedError();

  @override
  Future<UserProfile> me(String accessToken) => throw UnimplementedError();

  @override
  Future<UserProfile> updateProfile({
    required String accessToken,
    required String fullName,
    required String countryCode,
    required String phone,
  }) =>
      throw UnimplementedError();

  @override
  Future<UserProfile> acceptPrivacy(String accessToken) => throw UnimplementedError();

  @override
  Future<void> declinePrivacy(String accessToken) => throw UnimplementedError();

  @override
  Future<void> deleteAccount(String accessToken) => throw UnimplementedError();

  @override
  Future<GuestSessionInfo> startGuest() => throw UnimplementedError();

  @override
  Future<GuestSessionInfo> guestStatus() => throw UnimplementedError();

  @override
  Future<GuestSessionInfo> acceptGuestPrivacy() => throw UnimplementedError();

  @override
  Future<void> declineGuest() => throw UnimplementedError();

  @override
  Future<void> endGuest() => throw UnimplementedError();

  @override
  Future<void> transferGuestScans(String guestToken) => throw UnimplementedError();
}
