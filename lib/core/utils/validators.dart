import 'package:email_validator/email_validator.dart';

import '../localization/generated/app_localizations.dart';
import 'password_policy.dart';
import 'phone.dart';

class AppValidators {
  const AppValidators(this.s);

  final S s;

  String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return s.validationName;
    if (text.length < 2 || text.length > 80) return s.validationName;
    return null;
  }

  String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return s.validationRequired;
    if (!EmailValidator.validate(text)) return s.validationEmail;
    return null;
  }

  String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return s.validationRequired;
    if (!PasswordPolicy.isValid(text)) return s.validationPasswordStrength;
    return null;
  }

  String? loginPassword(String? value) {
    if ((value ?? '').isEmpty) return s.validationRequired;
    return null;
  }

  String? confirmPassword(String? value, String original) {
    if ((value ?? '').isEmpty) return s.validationRequired;
    if (value != original) return s.validationPasswordMatch;
    return null;
  }

  String? phone(String? value) {
    if ((value ?? '').trim().isEmpty) return s.validationRequired;
    if (!isValidNationalPhone(value!)) return s.validationPhone;
    return null;
  }

  String? omanPhone(String? value, {bool strict = true}) {
    final digits = digitsOnly(value ?? '');
    if (digits.isEmpty) return strict ? s.validationRequired : null;
    if (digits[0] != '7' && digits[0] != '9') return s.validationOmanStart;
    if (strict && !isValidOmanMobile(digits)) return s.validationOmanPhone;
    return null;
  }

  String? otp(String? value) {
    final text = digitsOnly(value ?? '');
    if (text.length != 6) return s.validationOtp;
    return null;
  }
}
