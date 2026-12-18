import 'biometric_policy.dart';

/// Local biometric gate. The secret itself never goes to the API or ordinary token storage.
abstract class BiometricAuth {
  Future<BiometricReadiness> readiness();

  Future<BiometricKind> kind();

  Future<bool> get enabled;

  Future<BiometricKind> savedKind();

  Future<String?> get sessionId;

  /// Biometric-only prompt. A device PIN does not count as success.
  Future<void> confirm({required String reason, required String cancelLabel});

  /// Stores [secret] so the OS requires biometrics before it can be read again.
  Future<void> protect(String secret, {required String reason, required String cancelLabel});

  /// Reads the secret. The OS prompts before the value is returned.
  Future<String> reveal({required String reason, required String cancelLabel});

  Future<void> deleteSecret();

  Future<void> remember({required String sessionId, required BiometricKind kind});

  Future<void> forget();
}
