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

/// Consent card shown after registration. Layout matches the existing Privacy Message.
class PrivacyMessageScreen extends StatefulWidget {
  const PrivacyMessageScreen({super.key});

  @override
  State<PrivacyMessageScreen> createState() => _PrivacyMessageScreenState();
}

class _PrivacyMessageScreenState extends State<PrivacyMessageScreen> {
  bool _agreed = false;
  bool _saving = false;

  Future<void> _accept() async {
    if (_saving || !_agreed) return;
    final auth = context.read<AuthController>();
    final settings = context.read<SettingsController>();
    final s = context.s;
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
    context.go(auth.isAdmin ? '/admin/home' : '/app/home');
  }

  Future<void> _decline() async {
    await context.read<AuthController>().declinePrivacy();
    if (!mounted) return;
    context.go('/welcome');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    TextStyle type(double size, FontWeight weight, Color color, {double height = 1.35, TextDecoration? decoration}) {
      return TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, height: height, color: color, decoration: decoration, decorationColor: color);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: _MessageColors.background),
      child: Scaffold(
        backgroundColor: _MessageColors.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 56),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: const [BoxShadow(color: Color(0x140B1F33), blurRadius: 28, offset: Offset(0, 12))],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const ShieldEyeMark(size: 72),
                              const SizedBox(height: 16),
                              Text(s.privacyMessageTitle, textAlign: TextAlign.center, style: type(26, FontWeight.w800, _MessageColors.navy, height: 1.15)),
                              const SizedBox(height: 16),
                              Text(s.privacyMessageBody1, textAlign: TextAlign.center, style: type(16, FontWeight.w500, _MessageColors.navy, height: 1.4)),
                              const SizedBox(height: 16),
                              Text(s.privacyMessageBody2, textAlign: TextAlign.center, style: type(16, FontWeight.w500, _MessageColors.navy, height: 1.4)),
                              const SizedBox(height: 14),
                              TextButton(
                                onPressed: () => context.push('/privacy-notice'),
                                style: TextButton.styleFrom(
                                  foregroundColor: _MessageColors.teal,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(s.privacyMessageReadMore, style: type(16, FontWeight.w700, _MessageColors.teal, decoration: TextDecoration.underline)),
                              ),
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: () => setState(() => _agreed = !_agreed),
                                borderRadius: BorderRadius.circular(8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    _CheckBox(checked: _agreed),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(s.privacyMessageAgree, style: type(14.5, FontWeight.w500, _MessageColors.navy, height: 1.3))),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              SizedBox(
                                height: 52,
                                width: double.infinity,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: _agreed ? _MessageColors.teal : _MessageColors.disabled,
                                    borderRadius: BorderRadius.circular(28),
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: _agreed && !_saving ? _accept : null,
                                      borderRadius: BorderRadius.circular(28),
                                      child: Center(child: Text(s.privacyAccept, style: type(17, FontWeight.w700, _agreed ? Colors.white : _MessageColors.disabledText, height: 1))),
                                    ),
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _saving ? null : _decline,
                                child: Text(s.privacyDecline, style: type(16, FontWeight.w700, _MessageColors.navy, height: 1)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MessageColors {
  static const background = Color(0xFFF3FBFC);
  static const navy = Color(0xFF1B2A4A);
  static const teal = Color(0xFF12A8A0);
  static const disabled = Color(0xFFD7DDE6);
  static const disabledText = Color(0xFF8E97A6);
  static const line = Color(0xFFC5CDD8);
}

class _CheckBox extends StatelessWidget {
  const _CheckBox({required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: checked ? _MessageColors.teal : _MessageColors.line, width: 1.6),
      ),
      child: checked ? const Icon(Icons.check_rounded, size: 16, color: _MessageColors.teal) : null,
    );
  }
}
