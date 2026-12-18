import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/brand.dart';

class MintColors {
  static const background = Color(0xFFF5FBFC);
  static const mint = Color(0xFFEAF8F7);
  static const light = Color(0xFFDDF5F3);
  static const teal = Color(0xFF159F9F);
  static const deep = Color(0xFF08777B);
  static const bright = Color(0xFF39B8B2);
  static const navy = Color(0xFF0B1F33);
  static const secondary = Color(0xFF7B8995);
}

ThemeData mintFormTheme(ThemeData base) {
  const borderColor = Color(0xFFE3EFED);
  final family = base.textTheme.bodyLarge?.fontFamily ?? 'Inter';
  final border = OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: const BorderSide(color: borderColor));
  TextStyle inkStyle(double size, FontWeight weight) {
    return TextStyle(
      inherit: false,
      fontFamily: family,
      fontFamilyFallback: const ['Cairo', 'Inter'],
      color: MintColors.navy,
      fontSize: size,
      fontWeight: weight,
      height: 1.3,
      textBaseline: TextBaseline.alphabetic,
    );
  }

  final ink = TextTheme(
    displaySmall: inkStyle(32, FontWeight.w700),
    headlineMedium: inkStyle(26, FontWeight.w700),
    headlineSmall: inkStyle(22, FontWeight.w700),
    titleLarge: inkStyle(20, FontWeight.w600),
    titleMedium: inkStyle(16, FontWeight.w600),
    titleSmall: inkStyle(14, FontWeight.w600),
    bodyLarge: inkStyle(16, FontWeight.w500),
    bodyMedium: inkStyle(14, FontWeight.w500),
    bodySmall: inkStyle(12, FontWeight.w400).copyWith(color: MintColors.secondary),
    labelLarge: inkStyle(14, FontWeight.w600),
    labelMedium: inkStyle(12, FontWeight.w500),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: family,
    scaffoldBackgroundColor: MintColors.background,
    textTheme: ink,
    primaryTextTheme: ink,
    iconTheme: const IconThemeData(color: MintColors.secondary),
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: Brightness.light,
      applyThemeToAll: true,
      primaryColor: MintColors.teal,
      textTheme: CupertinoTextThemeData(
        primaryColor: MintColors.navy,
        textStyle: TextStyle(inherit: false, fontFamily: family, color: MintColors.navy, fontSize: 17),
      ),
    ),
    colorScheme: const ColorScheme.light(
      primary: MintColors.teal,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: MintColors.navy,
      onSurfaceVariant: MintColors.secondary,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      labelStyle: const TextStyle(color: MintColors.secondary, fontWeight: FontWeight.w500),
      floatingLabelStyle: const TextStyle(color: MintColors.teal, fontWeight: FontWeight.w600),
      prefixIconColor: MintColors.secondary,
      suffixIconColor: MintColors.secondary,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: const BorderSide(color: MintColors.teal, width: 1.4)),
      errorBorder: border.copyWith(borderSide: const BorderSide(color: Color(0xFFD14343))),
      focusedErrorBorder: border.copyWith(borderSide: const BorderSide(color: Color(0xFFD14343), width: 1.4)),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      side: const BorderSide(color: MintColors.teal, width: 1.6),
      fillColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? MintColors.teal : Colors.white),
      checkColor: const WidgetStatePropertyAll(Colors.white),
      visualDensity: VisualDensity.compact,
    ),
  );
}

/// Keeps the mint auth screens light even when the rest of the app is dark.
/// A dark phone otherwise paints the typed text the same color as the white field.
class MintTheme extends StatelessWidget {
  const MintTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Theme(
      data: mintFormTheme(Theme.of(context)),
      child: CupertinoTheme(
        data: const CupertinoThemeData(
          brightness: Brightness.light,
          applyThemeToAll: true,
          primaryColor: MintColors.teal,
          textTheme: CupertinoTextThemeData(
            primaryColor: MintColors.navy,
            textStyle: TextStyle(color: MintColors.navy, fontSize: 17),
          ),
        ),
        child: MediaQuery(
          data: media.copyWith(platformBrightness: Brightness.light),
          child: child,
        ),
      ),
    );
  }
}

class MintPage extends StatelessWidget {
  const MintPage({super.key, required this.child, this.back = false});

  final Widget child;
  final bool back;

  @override
  Widget build(BuildContext context) {
    return MintTheme(
      child: Scaffold(
        backgroundColor: MintColors.background,
        body: Stack(
          children: [
            const Positioned.fill(child: _MintField()),
            SafeArea(
              child: Column(
                children: [
                  if (back)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: IconButton(
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/welcome');
                          }
                        },
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: MintColors.navy),
                      ),
                    ),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TealMark extends StatelessWidget {
  const TealMark({super.key, this.size = 64, this.color = MintColors.teal});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ShieldEyeMark(size: size, color: color);
  }
}

class MintBrand extends StatelessWidget {
  const MintBrand({super.key, this.mark = 72});

  final double mark;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TealMark(size: mark),
        SizedBox(height: mark * 0.18),
        Text(
          'Cyber Sense',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: MintColors.navy, fontWeight: FontWeight.w700, fontSize: mark > 80 ? 34 : 22, height: 1.1),
        ),
      ],
    );
  }
}

class MintButton extends StatelessWidget {
  const MintButton({super.key, required this.label, required this.onPressed, this.loading = false, this.filled = true, this.arrow = false, this.height = 64, this.gradient, this.labelStyle});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool filled;
  final bool arrow;
  final double height;
  final Gradient? gradient;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height);
    final style = (Theme.of(context).textTheme.titleMedium ?? const TextStyle()).copyWith(
      color: filled ? Colors.white : MintColors.teal,
      fontWeight: FontWeight.w700,
      fontSize: 16,
      height: 1.1,
    ).merge(labelStyle);
    final labelWidget = loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: filled ? Colors.white : MintColors.teal),
          )
        : Padding(
            padding: EdgeInsets.symmetric(horizontal: arrow ? 48 : 16),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          );
    final child = SizedBox(
      height: height,
      width: double.infinity,
      child: arrow
          ? Stack(
              alignment: Alignment.center,
              children: [
                labelWidget,
                if (!loading) PositionedDirectional(end: 22, child: Icon(Icons.arrow_forward_rounded, color: filled ? Colors.white : MintColors.teal, size: 22)),
              ],
            )
          : Center(child: labelWidget),
    );

    if (!filled) {
      return OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: MintColors.teal,
          backgroundColor: Colors.white,
          side: const BorderSide(color: MintColors.teal, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: radius),
          padding: EdgeInsets.zero,
        ),
        child: child,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: gradient ?? const LinearGradient(colors: [Color(0xFF2BB8B1), Color(0xFF149E98)]),
        boxShadow: [BoxShadow(color: MintColors.teal.withValues(alpha: 0.16), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(onTap: loading ? null : onPressed, borderRadius: radius, child: child),
      ),
    );
  }
}

class _MintField extends StatelessWidget {
  const _MintField();

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(painter: _MintFieldPainter(), child: SizedBox.expand());
  }
}

class _MintFieldPainter extends CustomPainter {
  const _MintFieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [MintColors.background, MintColors.mint],
        ).createShader(rect),
    );
    canvas.drawCircle(Offset(-size.width * 0.16, -size.width * 0.02), size.width * 0.58, Paint()..color = MintColors.light.withValues(alpha: 0.9));
    canvas.drawCircle(Offset(size.width * 1.05, size.height * 0.18), size.width * 0.32, Paint()..color = MintColors.mint);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = MintColors.teal.withValues(alpha: 0.28);
    canvas.drawPath(
      Path()
        ..moveTo(-size.width * 0.04, size.height * 0.14)
        ..quadraticBezierTo(size.width * 0.32, size.height * 0.02, size.width * 0.7, size.height * 0.16),
      line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.48, size.height * 0.78)
        ..quadraticBezierTo(size.width * 0.78, size.height * 0.86, size.width * 1.04, size.height * 0.7),
      line,
    );
    canvas.drawCircle(Offset(size.width * 0.2, size.height * 0.09), 3.2, Paint()..color = MintColors.teal.withValues(alpha: 0.8));
    canvas.drawCircle(Offset(size.width * 0.86, size.height * 0.76), 2.6, Paint()..color = MintColors.teal.withValues(alpha: 0.55));
    final bottom = Path()
      ..moveTo(0, size.height * 0.9)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.8, size.width, size.height * 0.92)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(bottom, Paint()..color = MintColors.light.withValues(alpha: 0.7));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class GoogleGlyph extends StatelessWidget {
  const GoogleGlyph({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(18, 18), painter: _GoogleGlyphPainter());
  }
}

class _GoogleGlyphPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.22
      ..strokeCap = StrokeCap.butt;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius * 0.72), -math.pi / 4, math.pi * 1.15, false, paint..color = const Color(0xFF4285F4));
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius * 0.72), math.pi * 0.9, math.pi * 0.45, false, paint..color = const Color(0xFF34A853));
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius * 0.72), math.pi * 1.35, math.pi * 0.4, false, paint..color = const Color(0xFFFBBC05));
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius * 0.72), math.pi * 1.75, math.pi * 0.35, false, paint..color = const Color(0xFFEA4335));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
