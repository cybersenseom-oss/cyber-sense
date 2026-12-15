import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/extensions/context_x.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/cs_layout.dart';
import '../../state/settings_controller.dart';
import 'auth_chrome.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
  late final Animation<double> _fade = CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic);
  late final Animation<double> _scale = Tween<double>(begin: 0.94, end: 1).animate(_fade);

  @override
  void initState() {
    super.initState();
    _enter.forward();
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final slogan = Localizations.localeOf(context).languageCode == 'ar' ? s.appTagline : 'Think before you click';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: MintColors.background),
      child: Scaffold(
        backgroundColor: const Color(0xFFF4FBFC),
        body: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _WelcomeFieldPainter())),
            Positioned.fill(
              child: SafeArea(
              child: FadeTransition(
                opacity: _fade,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 28),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final mark = (constraints.maxWidth * 0.28).clamp(96.0, 112.0);
                      return Column(
                        children: [
                          const _LanguageChoice(),
                          const Spacer(flex: 4),
                          ScaleTransition(scale: _scale, child: ShieldEyeMark(size: mark)),
                          const SizedBox(height: 18),
                          const Text(
                            'Cyber Sense',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: MintColors.navy, fontWeight: FontWeight.w700, fontSize: 34, height: 1.05, letterSpacing: -0.6),
                          ),
                          const SizedBox(height: 8),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              slogan,
                              maxLines: 1,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: MintColors.secondary, fontWeight: FontWeight.w400, fontSize: 17, height: 1.2),
                            ),
                          ),
                          const Spacer(flex: 5),
                          MintButton(label: s.login, height: 58, arrow: true, onPressed: () => context.push('/login')),
                          const SizedBox(height: 14),
                          MintButton(label: s.createAccount, height: 58, filled: false, onPressed: () => context.push('/signup')),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageChoice extends StatelessWidget {
  const _LanguageChoice();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final settings = context.watch<SettingsController>();
    final code = settings.resolvedLocale().languageCode;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFD5EEEB)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _LangChip(label: s.english, selected: code == 'en', onTap: () => settings.setLocale(const Locale('en'))),
              _LangChip(label: s.arabic, selected: code == 'ar', onTap: () => settings.setLocale(const Locale('ar'))),
            ],
          ),
        ),
      ),
    );
  }
}

class _LangChip extends StatelessWidget {
  const _LangChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? MintColors.teal : Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : MintColors.secondary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeFieldPainter extends CustomPainter {
  const _WelcomeFieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFFF4FBFC));
    Offset p(double x, double y) => Offset(size.width * x, size.height * y);

    void wash(Offset center, double radius, Color color) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0.28), color.withValues(alpha: 0)],
            stops: const [0.0, 0.42, 1],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    wash(p(-0.18, -0.04), size.width * 1.05, const Color(0xFFA5DCDC));
    wash(p(-0.02, 0.78), size.width * 0.62, const Color(0xFFB7E6E4));
    wash(p(1.12, 1.02), size.width * 0.58, const Color(0xFFB9E7E5));

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    void curve(Offset a, Offset control, Offset b, Color color) {
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(control.dx, control.dy, b.dx, b.dy),
        line..color = color,
      );
    }

    Offset onCurve(Offset a, Offset control, Offset b, double t) {
      final u = 1 - t;
      return Offset(
        u * u * a.dx + 2 * u * t * control.dx + t * t * b.dx,
        u * u * a.dy + 2 * u * t * control.dy + t * t * b.dy,
      );
    }

    void dot(Offset at) {
      canvas.drawCircle(at, 8, Paint()..color = const Color(0xFFD5F3F1));
      canvas.drawCircle(at, 3.4, Paint()..color = const Color(0xFF2AA2B0));
    }

    final topInnerA = p(-0.02, 0.24);
    final topInnerC = p(0.34, -0.02);
    final topInnerB = p(0.73, 0.15);
    curve(p(-0.04, 0.10), p(0.42, -0.14), p(1.08, 0.02), const Color(0xFFD3EEEC));
    curve(p(-0.02, 0.16), p(0.38, -0.08), p(0.96, 0.07), const Color(0xFFC3E6E4));
    curve(topInnerA, topInnerC, topInnerB, const Color(0xFFA9D8D5));
    dot(topInnerB);

    final lowA = p(-0.06, 0.80);
    final lowC = p(0.16, 0.52);
    final lowB = p(0.52, 0.74);
    curve(lowA, lowC, lowB, const Color(0xFFA9D8D5));
    dot(onCurve(lowA, lowC, lowB, 0.62));

    final cornerA = p(0.62, 1.04);
    final cornerC = p(0.98, 0.78);
    final cornerB = p(1.08, 0.66);
    curve(cornerA, cornerC, cornerB, const Color(0xFFC3E6E4));
    dot(onCurve(cornerA, cornerC, cornerB, 0.55));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
