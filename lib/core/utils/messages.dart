import '../localization/generated/app_localizations.dart';
import '../network/api_exception.dart';

String messageFor(S s, Object error) {
  if (error is ApiException) {
    return switch (error.code) {
      'INVALID_CREDENTIALS' => s.invalidCredentials,
      'ACCOUNT_BANNED' => s.accountBanned,
      'ACCOUNT_INACTIVE' => s.accountInactive,
      'INVALID_OTP' => s.otpFailed,
      'OTP_EXPIRED' => s.otpExpired,
      'RESET_ALREADY_USED' => s.resetAlreadyUsed,
      'TOO_MANY_ATTEMPTS' => s.tooManyAttempts,
      'OTP_LOCKED' => s.otpLocked,
      'RESEND_TOO_SOON' => s.resendTooSoon,
      'RESEND_COOLDOWN' => s.resendTooSoon,
      'RESEND_LIMIT_REACHED' => s.otpResendLimit,
      'PHONE_NOT_FOUND' => s.phoneNotFound,
      'EMAIL_IN_USE' => s.emailInUse,
      'PHONE_IN_USE' => s.phoneInUse,
      'OTP_SEND_FAILED' => s.otpSendFailed,
      'WHATSAPP_DELIVERY_FAILED' => s.otpSendFailed,
      'FORBIDDEN' => s.forbidden,
      'NETWORK' => s.networkError,
      'SERVER' => s.serverError,
      'INTERNAL' => s.serverError,
      'UNAUTHORIZED' => s.unauthorizedError,
      'CONSENT_REQUIRED' => s.consentRequired,
      'GUEST_EXPIRED' => s.guestExpired,
      'VALIDATION' => _validationMessage(s, error.message),
      _ => error.message ?? s.unknownError,
    };
  }
  return s.unknownError;
}

String _validationMessage(S s, String? message) {
  if (message != null && message.startsWith('Password must be')) return s.validationPasswordStrength;
  return message ?? s.validationRequired;
}
