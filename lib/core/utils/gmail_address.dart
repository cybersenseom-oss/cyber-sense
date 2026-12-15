import 'package:flutter/services.dart';

/// Fixed account email domain shown on login/signup.
const String accountEmailDomain = '@gmail.com';

/// Builds `local@gmail.com` from the local-part typed in the field.
String gmailAddress(String? value) {
  final local = (value ?? '').trim();
  if (local.isEmpty) return '';
  return '$local$accountEmailDomain';
}

/// Keeps only the local-part in the field; strips a pasted account domain.
class GmailLocalFormatter extends TextInputFormatter {
  const GmailLocalFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text.replaceAll(RegExp(r'\s'), '');
    final domain = accountEmailDomain.toLowerCase();
    if (text.toLowerCase().endsWith(domain)) {
      text = text.substring(0, text.length - domain.length);
    }
    text = text.replaceAll('@', '');
    if (text == newValue.text) return newValue;
    final offset = newValue.selection.baseOffset.clamp(0, text.length);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: offset));
  }
}
