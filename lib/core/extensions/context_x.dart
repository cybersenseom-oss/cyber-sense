import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/theme/app_colors.dart';
import '../localization/generated/app_localizations.dart';

extension ContextX on BuildContext {
  S get s => S.of(this);

  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get ink => isDark ? Colors.white : const Color(0xFF11152F);

  Color get muted => isDark ? const Color(0xFFD1D5DB) : const Color(0xFF69748F);

  Color get page => isDark ? AppColors.darkScaffold : Colors.white;

  Color get card => isDark ? AppColors.darkCard : Colors.white;

  Color get fieldFill => isDark ? const Color(0xFF0C1E21) : const Color(0xFFF4F7FA);

  /// Typed text that cannot inherit a parent color. On iOS a dark phone
  /// otherwise paints white glyphs on a white field.
  TextStyle fieldStyle({double size = 16, Color? color}) {
    final family = text.bodyLarge?.fontFamily ?? 'Inter';
    return TextStyle(
      inherit: false,
      fontFamily: family,
      fontFamilyFallback: const ['Cairo', 'Inter'],
      color: color ?? (isDark ? const Color(0xFFF9FAFB) : const Color(0xFF0B1F33)),
      fontSize: size,
      fontWeight: FontWeight.w600,
      height: 1.25,
      textBaseline: TextBaseline.alphabetic,
      decoration: TextDecoration.none,
    );
  }

  SystemUiOverlayStyle get overlay => (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent);

  Color wash(Color pastel, Color accent) => isDark ? Color.alphaBlend(accent.withValues(alpha: 0.28), card) : pastel;

  ColorScheme get colors => Theme.of(this).colorScheme;

  TextTheme get text => Theme.of(this).textTheme;
}
