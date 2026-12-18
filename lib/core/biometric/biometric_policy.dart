/// Device signals used to decide whether a biometric prompt is honest.
/// Weak biometrics are excluded so a device PIN is never labeled as Face ID or a fingerprint.
enum ReportedBiometric { face, fingerprint, iris, strong, weak }

enum BiometricKind { none, face, fingerprint }

enum BiometricReadiness { ready, unsupported, notEnrolled }

class BiometricPromptException implements Exception {
  const BiometricPromptException(this.code);

  final String code;
}

BiometricReadiness readinessFor({
  required bool deviceSupported,
  required bool canCheck,
  required List<ReportedBiometric> enrolled,
}) {
  if (!deviceSupported) return BiometricReadiness.unsupported;
  if (!canCheck) return BiometricReadiness.notEnrolled;
  final strong = enrolled.any((item) => item != ReportedBiometric.weak);
  if (enrolled.isEmpty || strong) return BiometricReadiness.ready;
  return BiometricReadiness.unsupported;
}

BiometricKind kindFor(List<ReportedBiometric> enrolled) {
  if (enrolled.contains(ReportedBiometric.face)) return BiometricKind.face;
  if (enrolled.contains(ReportedBiometric.fingerprint) ||
      enrolled.contains(ReportedBiometric.iris) ||
      enrolled.contains(ReportedBiometric.strong) ||
      enrolled.isEmpty) {
    return BiometricKind.fingerprint;
  }
  return BiometricKind.none;
}
