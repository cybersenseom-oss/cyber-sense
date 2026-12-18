import 'package:biometric_storage/biometric_storage.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../storage/token_store.dart';
import 'biometric_auth.dart';
import 'biometric_policy.dart';

/// Face ID and fingerprint support.
///
/// Capability comes from `local_auth` with biometric-only prompts.
/// The login secret is stored by `biometric_storage` with authentication required,
/// Android biometric-only access, and iOS `biometryCurrentSet` so an enrollment
/// change invalidates it. Nothing biometric is sent to the API.
class DeviceBiometricAuth implements BiometricAuth {
  DeviceBiometricAuth({LocalAuthentication? localAuth, SecureVault? config})
      : _localAuth = localAuth ?? LocalAuthentication(),
        _config = config ?? FlutterSecureVault();

  final LocalAuthentication _localAuth;
  final SecureVault _config;
  Future<BiometricStorageFile>? _file;

  static const _enabledKey = 'cs_bio_enabled';
  static const _sessionKey = 'cs_bio_session';
  static const _kindKey = 'cs_bio_kind';
  static const _storeName = 'cyber_sense_biometric_login';

  Future<BiometricStorageFile> _vault() {
    return _file ??= BiometricStorage().getStorage(
      _storeName,
      options: StorageFileInitOptions(
        authenticationRequired: true,
        authenticationValidityDurationSeconds: -1,
        androidBiometricOnly: true,
        darwinBiometricOnly: true,
      ),
    );
  }

  PromptInfo _prompt(String reason, String cancelLabel) {
    return PromptInfo(
      androidPromptInfo: AndroidPromptInfo(title: reason, negativeButton: cancelLabel),
      iosPromptInfo: IosPromptInfo(saveTitle: reason, accessTitle: reason),
      macOsPromptInfo: IosPromptInfo(saveTitle: reason, accessTitle: reason),
    );
  }

  @override
  Future<BiometricReadiness> readiness() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      final enrolled = await _localAuth.getAvailableBiometrics();
      return readinessFor(
        deviceSupported: supported,
        canCheck: canCheck,
        enrolled: enrolled.map(_reported).whereType<ReportedBiometric>().toList(),
      );
    } catch (_) {
      return BiometricReadiness.unsupported;
    }
  }

  @override
  Future<BiometricKind> kind() async {
    try {
      final enrolled = await _localAuth.getAvailableBiometrics();
      return kindFor(enrolled.map(_reported).whereType<ReportedBiometric>().toList());
    } catch (_) {
      return BiometricKind.fingerprint;
    }
  }

  @override
  Future<bool> get enabled async {
    try {
      return await _config.read(_enabledKey) == '1';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<BiometricKind> savedKind() async {
    try {
      return switch (await _config.read(_kindKey)) {
        'face' => BiometricKind.face,
        'fingerprint' => BiometricKind.fingerprint,
        _ => kind(),
      };
    } catch (_) {
      return BiometricKind.fingerprint;
    }
  }

  @override
  Future<String?> get sessionId async {
    try {
      final value = await _config.read(_sessionKey);
      if (value == null || value.isEmpty) return null;
      return value;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> confirm({required String reason, required String cancelLabel}) async {
    if (reason.isEmpty || cancelLabel.isEmpty) throw const BiometricPromptException('BIOMETRIC_FAILED');
    try {
      final accepted = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );
      if (!accepted) throw const BiometricPromptException('BIOMETRIC_FAILED');
    } on LocalAuthException catch (error) {
      throw BiometricPromptException(_localCode(error.code));
    } catch (error) {
      if (error is BiometricPromptException) rethrow;
      throw const BiometricPromptException('BIOMETRIC_FAILED');
    }
  }

  @override
  Future<void> protect(String secret, {required String reason, required String cancelLabel}) async {
    if (secret.isEmpty) throw const BiometricPromptException('BIOMETRIC_FAILED');
    try {
      final file = await _vault();
      await file.write(secret, promptInfo: _prompt(reason, cancelLabel));
    } catch (error) {
      if (error is BiometricPromptException) rethrow;
      _mapStorage(error);
    }
  }

  @override
  Future<String> reveal({required String reason, required String cancelLabel}) async {
    try {
      final file = await _vault();
      final secret = await file.read(promptInfo: _prompt(reason, cancelLabel));
      if (secret == null || secret.isEmpty) {
        throw const BiometricPromptException('BIOMETRIC_ENROLLMENT_CHANGED');
      }
      return secret;
    } catch (error) {
      if (error is BiometricPromptException) rethrow;
      _mapStorage(error);
    }
  }

  @override
  Future<void> deleteSecret() async {
    try {
      final file = await _vault();
      await file.delete();
    } catch (_) {
      _file = null;
    }
  }

  @override
  Future<void> remember({required String sessionId, required BiometricKind kind}) async {
    try {
      await _config.write(_enabledKey, '1');
      await _config.write(_sessionKey, sessionId);
      await _config.write(_kindKey, kind == BiometricKind.face ? 'face' : 'fingerprint');
    } catch (_) {
      throw const BiometricPromptException('BIOMETRIC_FAILED');
    }
  }

  @override
  Future<void> forget() async {
    try {
      await _config.delete(_enabledKey);
      await _config.delete(_sessionKey);
      await _config.delete(_kindKey);
    } catch (_) {
      throw const BiometricPromptException('BIOMETRIC_FAILED');
    }
  }

  ReportedBiometric? _reported(BiometricType type) {
    return switch (type) {
      BiometricType.face => ReportedBiometric.face,
      BiometricType.fingerprint => ReportedBiometric.fingerprint,
      BiometricType.iris => ReportedBiometric.iris,
      BiometricType.strong => ReportedBiometric.strong,
      BiometricType.weak => ReportedBiometric.weak,
    };
  }

  String _localCode(LocalAuthExceptionCode code) {
    return switch (code) {
      LocalAuthExceptionCode.userCanceled || LocalAuthExceptionCode.systemCanceled || LocalAuthExceptionCode.timeout => 'BIOMETRIC_CANCELLED',
      LocalAuthExceptionCode.temporaryLockout || LocalAuthExceptionCode.biometricLockout => 'BIOMETRIC_LOCKOUT',
      LocalAuthExceptionCode.noBiometricsEnrolled || LocalAuthExceptionCode.noCredentialsSet => 'BIOMETRIC_NOT_ENROLLED',
      LocalAuthExceptionCode.noBiometricHardware ||
      LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable ||
      LocalAuthExceptionCode.uiUnavailable => 'BIOMETRIC_UNAVAILABLE',
      _ => 'BIOMETRIC_FAILED',
    };
  }

  Never _mapStorage(Object error) {
    if (error is AuthException) {
      switch (error.code) {
        case AuthExceptionCode.userCanceled:
        case AuthExceptionCode.canceled:
        case AuthExceptionCode.timeout:
          throw const BiometricPromptException('BIOMETRIC_CANCELLED');
        case AuthExceptionCode.unknown:
        case AuthExceptionCode.linuxAppArmorDenied:
          throw const BiometricPromptException('BIOMETRIC_FAILED');
      }
    }
    if (error is PlatformException) {
      final blob = '${error.code} ${error.message ?? ''}'.toLowerCase();
      if (blob.contains('usercancel') || blob.contains('user cancel')) {
        throw const BiometricPromptException('BIOMETRIC_CANCELLED');
      }
      if (blob.contains('invalidat') || blob.contains('biometry') || blob.contains('-25293') || blob.contains('securityerror')) {
        throw const BiometricPromptException('BIOMETRIC_ENROLLMENT_CHANGED');
      }
    }
    throw const BiometricPromptException('BIOMETRIC_FAILED');
  }
}
