import 'package:flutter/material.dart';

import '../../config/theme/app_colors.dart';
import '../localization/generated/app_localizations.dart';

extension ContextX on BuildContext {
  S get s => S.of(this);

  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get ink => isDark ? Colors.white : const Color(0xFF11152F);

  Color get muted => isDark ? const Color(0xFFD1D5DB) : const Color(0xFF69748F);

  Color get page => isDark ? AppColors.darkScaffold : Colors.white;

  Color get card => isDark ? AppColors.darkCard : Colors.white;

  ColorScheme get colors => Theme.of(this).colorScheme;

  TextTheme get text => Theme.of(this).textTheme;
}
