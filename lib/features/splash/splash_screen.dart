import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/extensions/context_x.dart';
import '../../core/widgets/brand.dart';
import '../../state/auth_controller.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  static const _deep = Color(0xFF003F46);

  late final AnimationController _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  late final AnimationController _ambient = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600));
  late final Animation<double> _fade = CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic);
  late final Animation<double> _scale = Tween<double>(begin: 0.94, end: 1).animate(_fade);

  @override
  void initState() {
    super.initState();
    _enter.forward();
    _ambient.repeat();
    Future<void>.delayed(const Duration(milliseconds: 2500), () {
      if (!mounted) return;
      _ambient.stop();
      context.read<AuthController>().finishSplash();
    });
  }

  @override
  void dispose() {
    _enter.dispose();
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tagline = Localizations.localeOf(context).languageCode == 'ar' ? context.s.appTagline : 'Think before you click';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: _deep),
      child: Scaffold(
        backgroundColor: _deep,
        body: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _ambient,
                builder: (context, _) => CustomPaint(painter: _SplashFieldPainter(_ambient.value)),
              ),
            ),
            Positioned.fill(
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final mark = (constraints.maxWidth * 0.28).clamp(96.0, 112.0);
                    return FadeTransition(
                      opacity: _fade,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Column(
                          children: [
                            const Spacer(flex: 5),
                            ScaleTransition(scale: _scale, child: ShieldEyeMark(size: mark, color: Colors.white)),
                            const SizedBox(height: 26),
                            const Text(
                              'Cyber Sense',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFFFFFFFF), fontWeight: FontWeight.w700, fontSize: 32, height: 1.1, letterSpacing: -0.3),
                            ),
                            const SizedBox(height: 10),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                tagline,
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontWeight: FontWeight.w400, fontSize: 17, height: 1.2),
                              ),
                            ),
                            const Spacer(flex: 6),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashFieldPainter extends CustomPainter {
  const _SplashFieldPainter(this.t);

  final double t;

  static const _deep = Color(0xFF003F46);
  static const _dark = Color(0xFF00545B);
  static const _primary = Color(0xFF087F86);
  static const _turquoise = Color(0xFF16A6A6);
  static const _cyan = Color(0xFF42D6D0);
  static const _glow = Color(0xFFA0FFF5);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.15, 0.35),
          radius: 1.15,
          colors: [Color(0xFF0E7A82), _primary, _dark, _deep],
          stops: [0, 0.38, 0.72, 1],
        ).createShader(rect),
    );

    final pulse = 0.55 + 0.45 * math.sin(t * math.pi * 2);
    canvas.drawCircle(Offset(size.width * 0.2, size.height * 0.16), size.width * 0.7, Paint()..color = _turquoise.withValues(alpha: 0.12));
    canvas.drawCircle(Offset(size.width * 0.05, size.height * 0.92), size.width * 0.62, Paint()..color = _cyan.withValues(alpha: 0.16 + 0.06 * pulse));

    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = _glow.withValues(alpha: 0.28);
    canvas.drawArc(Rect.fromCircle(center: Offset(size.width * 0.15, size.height * 0.02), radius: size.width * 0.95), 0.15, 1.55, false, arc);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(size.width * 0.05, -size.height * 0.04), radius: size.width * 0.72),
      0.25,
      1.25,
      false,
      arc..color = _cyan.withValues(alpha: 0.22 + 0.08 * pulse),
    );
    canvas.drawArc(Rect.fromCircle(center: Offset(size.width * 0.55, size.height * 0.78), radius: size.width * 0.85), 2.5, 1.15, false, arc..color = _glow.withValues(alpha: 0.2));

    _node(canvas, Offset(size.width * 0.18, size.height * 0.2), 3.4, pulse);
    _node(canvas, Offset(size.width * 0.1, size.height * 0.1), 2.2, 1 - pulse);
    _node(canvas, Offset(size.width * 0.72, size.height * 0.86), 2.6, pulse);
    _node(canvas, Offset(size.width * 0.42, size.height * 0.9), 2.1, 1 - pulse);

    _globe(canvas, size, pulse);
  }

  void _node(Canvas canvas, Offset center, double radius, double pulse) {
    canvas.drawCircle(center, radius * 3.2, Paint()..color = _glow.withValues(alpha: 0.10 * pulse));
    canvas.drawCircle(center, radius, Paint()..color = _glow.withValues(alpha: 0.45 + 0.4 * pulse));
  }

  void _globe(Canvas canvas, Size size, double pulse) {
    final center = Offset(-size.width * 0.02, size.height * 1.04);
    final radius = size.width * 0.78;
    final visible = Path()..addRect(Offset.zero & size);
    canvas.save();
    canvas.clipPath(visible);

    canvas.drawCircle(center, radius * 1.04, Paint()..color = _cyan.withValues(alpha: 0.10 + 0.05 * pulse));
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF0A6A72).withValues(alpha: 0.35));
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..color = _glow.withValues(alpha: 0.42 + 0.12 * pulse);
    canvas.drawCircle(center, radius, stroke);

    for (var i = 1; i <= 4; i++) {
      canvas.drawOval(
        Rect.fromCenter(center: center, width: radius * 2, height: radius * (0.22 * i)),
        stroke..color = _glow.withValues(alpha: 0.28),
      );
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    for (var i = -3; i <= 4; i++) {
      canvas.save();
      canvas.rotate(i * 0.32);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: radius * 0.55, height: radius * 2), stroke..color = _cyan.withValues(alpha: 0.26));
      canvas.restore();
    }
    canvas.restore();

    final points = <Offset>[
      center + Offset(radius * 0.42, -radius * 0.62),
      center + Offset(radius * 0.62, -radius * 0.38),
      center + Offset(radius * 0.28, -radius * 0.34),
      center + Offset(radius * 0.50, -radius * 0.18),
      center + Offset(radius * 0.74, -radius * 0.16),
      center + Offset(radius * 0.36, -radius * 0.08),
      center + Offset(radius * 0.58, -radius * 0.48),
    ];
    final link = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = _glow.withValues(alpha: 0.28);
    const links = [(0, 2), (0, 6), (6, 1), (2, 3), (3, 4), (2, 5), (3, 5), (1, 4)];
    for (final pair in links) {
      canvas.drawLine(points[pair.$1], points[pair.$2], link);
    }
    for (var i = 0; i < points.length; i++) {
      final glow = i.isEven ? pulse : 1 - pulse;
      canvas.drawCircle(points[i], 5.5, Paint()..color = _glow.withValues(alpha: 0.08 * glow));
      canvas.drawCircle(points[i], 1.8, Paint()..color = _glow.withValues(alpha: 0.7));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SplashFieldPainter oldDelegate) => oldDelegate.t != t;
}
