import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme/app_colors.dart';
import '../../core/extensions/context_x.dart';
import '../../core/widgets/brand.dart';
import '../../state/auth_controller.dart';

const _privacyContact = 'cybersenseom@gmail.com';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final admin = context.read<AuthController>().isAdmin;
    context.go(admin ? '/admin/settings' : '/app/account/settings');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    TextStyle style({required double size, required FontWeight weight, double height = 1.35, Color? color}) {
      return TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, height: height, color: color ?? context.ink);
    }

    final sections = [
      (s.privacyCollectTitle, s.privacyCollectBody),
      (s.privacyEmailTitle, s.privacyEmailBody),
      (s.privacyLinkTitle, s.privacyLinkBody),
      (s.privacyUseTitle, s.privacyUseBody),
      (s.privacyRetentionTitle, s.privacyRetentionBody),
      (s.privacyShareTitle, s.privacyShareBody),
      (s.privacyRightsTitle, s.privacyRightsBody),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (context.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: context.page,
        body: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _PrivacyBackdropPainter(dark: context.isDark))),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final pad = constraints.maxWidth * 0.075;
                  return ListView(
                    padding: EdgeInsets.fromLTRB(pad, 8, pad, 28),
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: IconButton(
                          onPressed: () => _leave(context),
                          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: context.ink),
                        ),
                      ),
                      const Center(child: ShieldEyeMark(size: 48)),
                      const SizedBox(height: 8),
                      Text('Cyber Sense', textAlign: TextAlign.center, style: style(size: 18, weight: FontWeight.w700, height: 1.1)),
                      const SizedBox(height: 18),
                      Text(s.privacyScreenTitle, textAlign: TextAlign.center, style: style(size: 28, weight: FontWeight.w800, height: 1.15)),
                      const SizedBox(height: 12),
                      Text(s.privacyIntro, textAlign: TextAlign.center, style: style(size: 14, weight: FontWeight.w400, height: 1.4)),
                      const SizedBox(height: 18),
                      for (final section in sections) ...[
                        Text(section.$1, style: style(size: 15.5, weight: FontWeight.w800, height: 1.25)),
                        const SizedBox(height: 4),
                        Text(section.$2, style: style(size: 14, weight: FontWeight.w400, height: 1.4)),
                        const SizedBox(height: 12),
                        Divider(height: 1, thickness: 1, color: context.isDark ? AppColors.darkDivider : _PrivacyColors.line),
                        const SizedBox(height: 12),
                      ],
                      Text(s.privacyContactTitle, style: style(size: 15.5, weight: FontWeight.w800, height: 1.25)),
                      const SizedBox(height: 4),
                      Text(s.privacyContactBody, style: style(size: 14, weight: FontWeight.w400, height: 1.4)),
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: () => launchUrl(Uri(scheme: 'mailto', path: _privacyContact), mode: LaunchMode.externalApplication),
                          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                          child: Text(
                            '${s.privacyContactEmailLabel}: $_privacyContact',
                            style: style(size: 14, weight: FontWeight.w700, color: const Color(0xFF12A8A0)),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyColors {
  static const line = Color(0xFFE6E6E8);
}

class _PrivacyBackdropPainter extends CustomPainter {
  const _PrivacyBackdropPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(Offset(-size.width * 0.08, size.height * 0.02), size.width * 0.38, Paint()..color = AppColors.decorBlob(dark));
    canvas.drawCircle(Offset(size.width * 1.05, size.height * 0.06), size.width * 0.28, Paint()..color = AppColors.decorMist(dark));
    canvas.drawArc(
      Rect.fromCircle(center: Offset(size.width * 0.08, 0), radius: size.width * 0.42),
      0,
      math.pi / 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..color = AppColors.decorBandSoft(dark),
    );
  }

  @override
  bool shouldRepaint(covariant _PrivacyBackdropPainter oldDelegate) => oldDelegate.dark != dark;
}
