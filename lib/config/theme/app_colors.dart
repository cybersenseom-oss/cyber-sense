import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary Brand Colors — blue leaning green
  static const Color primary = Color(0xFF0E6B73);
  static const Color primaryLight = Color(0xFF1A8A8F);
  static const Color primaryDark = Color(0xFF08474D);
  static const Color primarySurface = Color(0xFFE5F4F4);

  // Accent Colors
  static const Color accent = Color(0xFF1AA3A0);
  static const Color accentLight = Color(0xFF7DCFCB);
  static const Color accentSurface = Color(0xFFD8F3F1);

  // Light Theme Colors
  static const Color lightBackground = Color(0xFFF7FAFA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightDivider = Color(0xFFE5E7EB);
  static const Color lightTextPrimary = Color(0xFF111827);
  static const Color lightTextSecondary = Color(0xFF6B7280);
  static const Color lightTextHint = Color(0xFF9CA3AF);
  static const Color lightInputFill = Color(0xFFF3F4F6);
  static const Color lightInputBorder = Color(0xFFD1D5DB);
  static const Color lightScaffold = Color(0xFFF3F7F7);
  static const Color iconActiveDark = Color(0xFFC9EFEB);

  // Dark Theme Colors
  static const Color darkBackground = Color(0xFF0B181A);
  static const Color darkSurface = Color(0xFF102326);
  static const Color darkCard = Color(0xFF153033);
  static const Color darkDivider = Color(0xFF234448);
  static const Color darkTextPrimary = Color(0xFFF9FAFB);
  static const Color darkTextSecondary = Color(0xFF9CA3AF);
  static const Color darkTextHint = Color(0xFF6B7280);
  static const Color darkInputFill = Color(0xFF153033);
  static const Color darkInputBorder = Color(0xFF2A5256);
  static const Color darkScaffold = Color(0xFF071214);
  static const Color darkTint = Color(0xFF123438);

  static Color decorBlob(bool dark) => dark ? const Color(0xFF12343A) : const Color(0xFFEAFBFC);
  static Color decorMist(bool dark) => dark ? const Color(0xFF0E2A2E) : const Color(0xFFF3FBFE);
  static Color decorBand(bool dark) => dark ? const Color(0xFF0C262A) : const Color(0xFFE7FBF8);
  static Color decorBandSoft(bool dark) => dark ? const Color(0xFF102E33) : const Color(0xFFF4FBFE);
  static Color decorLine(bool dark) => dark ? const Color(0xFF1C6A64) : const Color(0xFF8FE8DC);
  static Color decorLineSoft(bool dark) => dark ? const Color(0xFF164E4A) : const Color(0xFFC9F3EE);
  static Color decorSpark(bool dark) => dark ? const Color(0xFF1AA89A) : const Color(0xFF7EE8DA);
  static const Color decorDot = Color(0xFF2ADCC4);

  // Semantic Colors
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFFDBEAFE);

  // Gradient
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, accent],
  );

  static const LinearGradient darkGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [darkSurface, Color(0xFF0E3034)],
  );

  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [primaryDark, primary, primaryLight],
  );
}
