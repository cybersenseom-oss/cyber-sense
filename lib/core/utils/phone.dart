const _westernDigits = '0123456789';
const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';
const _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

String toWesternDigits(String value) {
  final buffer = StringBuffer();
  for (final char in value.split('')) {
    final arabic = _arabicDigits.indexOf(char);
    if (arabic >= 0) {
      buffer.write(_westernDigits[arabic]);
      continue;
    }
    final persian = _persianDigits.indexOf(char);
    if (persian >= 0) {
      buffer.write(_westernDigits[persian]);
      continue;
    }
    buffer.write(char);
  }
  return buffer.toString();
}

String toArabicDigits(String value) {
  final western = toWesternDigits(value);
  final buffer = StringBuffer();
  for (final char in western.split('')) {
    final index = _westernDigits.indexOf(char);
    buffer.write(index >= 0 ? _arabicDigits[index] : char);
  }
  return buffer.toString();
}

String digitsOnly(String value) => toWesternDigits(value).replaceAll(RegExp(r'\D'), '');

String toE164(String dial, String national) {
  final code = digitsOnly(dial);
  final number = digitsOnly(national);
  return '+$code$number';
}

String maskPhone(String e164) {
  if (e164.length <= 6) return e164;
  final start = e164.substring(0, e164.length > 6 ? 4 : 2);
  final end = e164.substring(e164.length - 3);
  return '$start••••$end';
}

bool isValidNationalPhone(String value) {
  final digits = digitsOnly(value);
  return digits.length >= 7 && digits.length <= 12;
}

bool isValidOmanMobile(String value) {
  final digits = digitsOnly(value);
  return RegExp(r'^[79]\d{7}$').hasMatch(digits);
}
