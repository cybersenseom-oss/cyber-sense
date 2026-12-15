import 'package:flutter/services.dart';

/// Keeps English letters, spaces, hyphens, and apostrophes.
final TextInputFormatter englishNameFormatter = FilteringTextInputFormatter.allow(RegExp(r"[A-Za-z '\-]"));

/// Keeps the characters used in an English email address.
final TextInputFormatter englishEmailFormatter = FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9@._%+\-]'));

/// Keeps English keyboard characters and drops Arabic and other scripts.
final TextInputFormatter englishPasswordFormatter = FilteringTextInputFormatter.allow(RegExp('[\u0020-\u007E]'));

/// Keeps the English characters allowed in the email local-part before the domain.
final TextInputFormatter englishGmailLocalFormatter = FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9._+\-]'));
