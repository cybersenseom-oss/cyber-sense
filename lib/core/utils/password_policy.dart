/// New-password rules shared by the forms and the on-device preview.
/// Login does not use this check, so existing accounts can still sign in.
class PasswordPolicy {
  static const specials = r'~*!@#$%_+?.:;{}';
  static const _upper = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const _lower = 'abcdefghijklmnopqrstuvwxyz';
  static const _digits = '0123456789';

  static bool lengthOk(String value) => value.length >= 9 && value.length <= 16;

  static bool upperOk(String value) => value.split('').any(_upper.contains);

  static bool lowerOk(String value) => value.split('').any(_lower.contains);

  static bool digitOk(String value) => value.split('').any(_digits.contains);

  static bool specialOk(String value) {
    final characters = value.split('');
    return characters.any(specials.contains) && characters.every(_allowed);
  }

  static bool isValid(String value) => lengthOk(value) && upperOk(value) && lowerOk(value) && digitOk(value) && specialOk(value);

  static bool _allowed(String character) => _upper.contains(character) || _lower.contains(character) || _digits.contains(character) || specials.contains(character);
}
