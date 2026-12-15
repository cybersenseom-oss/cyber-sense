import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/extensions/context_x.dart';
import '../../core/utils/messages.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/cs_layout.dart';
import '../../state/auth_controller.dart';
import '../../state/settings_controller.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  bool _agreed = false;
  bool _saving = false;

  void _leave() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final admin = context.read<AuthController>().isAdmin;
    context.go(admin ? '/admin/settings' : '/app/account/settings');
  }

  Future<void> _accept() async {
    if (_saving || !_agreed) return;
    final auth = context.read<AuthController>();
    final settings = context.read<SettingsController>();
    final s = context.s;
    final required = auth.isGuest || auth.user?.privacyAccepted != true;
    setState(() => _saving = true);
    try {
      await auth.acceptPrivacy();
      await settings.acceptPrivacy();
      if (auth.guestToken != null && auth.user != null && mounted) {
        final move = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(s.guestTransferTitle),
            content: Text(s.guestTransferBody),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.guestTransferNo)),
              TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.guestTransferYes)),
            ],
          ),
        );
        if (move == true) {
          await auth.transferGuestScans();
        } else {
          await auth.forgetGuestToken();
        }
      }
    } catch (error) {
      if (mounted) showAppMessage(context, messageFor(s, error), error: true);
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    if (!required && context.canPop()) {
      context.pop();
      return;
    }
    context.go(auth.isAdmin ? '/admin/home' : '/app/home');
  }

  Future<void> _decline() async {
    final auth = context.read<AuthController>();
    if (auth.user?.privacyAccepted == true) {
      _leave();
      return;
    }
    await auth.declinePrivacy();
    if (!mounted) return;
    context.go('/welcome');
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
            if (!context.isDark) const Positioned.fill(child: CustomPaint(painter: _PrivacyBackdropPainter())),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final pad = constraints.maxWidth * 0.075;
                  return ListView(
                    padding: EdgeInsets.fromLTRB(pad, 8, pad, 28),
                    children: [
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
                        const Divider(height: 1, thickness: 1, color: _PrivacyColors.line),
                        const SizedBox(height: 12),
                      ],
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => setState(() => _agreed = !_agreed),
                        borderRadius: BorderRadius.circular(8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _AgreeBox(checked: _agreed),
                            const SizedBox(width: 10),
                            Expanded(child: Text(s.privacyAgree, style: style(size: 14, weight: FontWeight.w400, height: 1.3))),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      _PillButton(
                        label: s.privacyAccept,
                        enabled: _agreed,
                        filled: true,
                        onPressed: _agreed && !_saving ? _accept : null,
                        style: style(size: 17, weight: FontWeight.w700, height: 1, color: Colors.white),
                      ),
                      const SizedBox(height: 12),
                      if (context.watch<AuthController>().isGuest && !context.watch<AuthController>().guestConsented)
                        TextButton(onPressed: () => context.push('/signup'), child: Text(s.guestCreateAccount, style: style(size: 15, weight: FontWeight.w700, height: 1, color: _PrivacyColors.teal))),
                      _PillButton(
                        label: s.privacyDecline,
                        enabled: true,
                        filled: false,
                        onPressed: _decline,
                        style: style(size: 17, weight: FontWeight.w700, height: 1, color: _PrivacyColors.teal),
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
  static const ink = Color(0xFF111426);
  static const teal = Color(0xFF0B9F91);
  static const line = Color(0xFFE6E6E8);
  static const box = Color(0xFF99999F);
}

class _AgreeBox extends StatelessWidget {
  const _AgreeBox({required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: checked ? _PrivacyColors.teal : _PrivacyColors.box, width: 1.6),
      ),
      child: checked ? const Icon(Icons.check_rounded, size: 16, color: _PrivacyColors.teal) : null,
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.enabled, required this.filled, required this.onPressed, required this.style});

  final String label;
  final bool enabled;
  final bool filled;
  final VoidCallback? onPressed;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final child = Center(child: Text(label, style: style));
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: filled
          ? DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  colors: enabled ? const [Color(0xFF16B9A5), Color(0xFF079C8D)] : const [Color(0xFFB7E4DE), Color(0xFFA9D5CF)],
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(onTap: onPressed, borderRadius: BorderRadius.circular(28), child: child),
              ),
            )
          : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _PrivacyColors.teal, width: 1.6),
                shape: const StadiumBorder(),
                backgroundColor: context.card,
              ),
              child: child,
            ),
    );
  }
}

class _PrivacyBackdropPainter extends CustomPainter {
  const _PrivacyBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(Offset(-size.width * 0.08, size.height * 0.02), size.width * 0.38, Paint()..color = const Color(0xFFE9FBFA));
    canvas.drawCircle(Offset(size.width * 1.05, size.height * 0.06), size.width * 0.28, Paint()..color = const Color(0xFFF3FBFE));
    canvas.drawArc(
      Rect.fromCircle(center: Offset(size.width * 0.08, 0), radius: size.width * 0.42),
      0,
      math.pi / 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..color = const Color(0xFFF7FEFD),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
