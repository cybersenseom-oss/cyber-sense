import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme/app_colors.dart';
import '../../core/biometric/biometric_policy.dart';
import '../../core/extensions/context_x.dart';
import '../../core/utils/messages.dart';
import '../../core/widgets/app_chrome.dart';
import '../../core/widgets/cs_layout.dart';
import '../../state/auth_controller.dart';

class BiometricLoginScreen extends StatefulWidget {
  const BiometricLoginScreen({super.key});

  @override
  State<BiometricLoginScreen> createState() => _BiometricLoginScreenState();
}

class _BiometricLoginScreenState extends State<BiometricLoginScreen> with WidgetsBindingObserver {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final auth = context.read<AuthController>();
    Future<void>.microtask(auth.refreshBiometricStatus);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<AuthController>().refreshBiometricStatus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final auth = context.watch<AuthController>();
    final dark = context.isDark;
    final titleColor = dark ? Colors.white : const Color(0xFF11152F);
    final bodyColor = dark ? const Color(0xFFE5E7EB) : const Color(0xFF192C52);
    final icon = auth.biometricKind == BiometricKind.face ? Icons.face_retouching_natural : Icons.fingerprint;
    final status = switch (auth.biometricReadiness) {
      BiometricReadiness.notEnrolled => s.biometricNotEnrolled,
      BiometricReadiness.unsupported => s.biometricUnavailable,
      BiometricReadiness.ready => auth.biometricEnabled ? s.biometricStatusOn : s.biometricStatusOff,
    };
    final canEnable = auth.biometricReadiness == BiometricReadiness.ready && !auth.biometricEnabled;
    final canDisable = auth.biometricEnabled;
    return AppPageShell(
      backgroundColor: dark ? AppColors.darkScaffold : Colors.white,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
        children: [
          AppPageHeader(showBell: false, foregroundColor: titleColor),
          const SizedBox(height: 8),
          Text(s.security, style: TextStyle(color: titleColor, fontWeight: FontWeight.w800, fontSize: 28, height: 1.1)),
          const SizedBox(height: 6),
          Text(s.biometricLogin, style: TextStyle(color: bodyColor, fontSize: 16, height: 1.35, fontWeight: FontWeight.w700)),
          const SizedBox(height: 28),
          Icon(icon, size: 72, color: dark ? AppColors.iconActiveDark : AppColors.primary),
          const SizedBox(height: 16),
          Text(status, style: TextStyle(color: bodyColor, fontSize: 15, height: 1.4)),
          const SizedBox(height: 24),
          if (canEnable)
            FilledButton(
              onPressed: _busy ? null : () => _run(enable: true),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: Text(s.enableBiometricLogin),
            ),
          if (canDisable)
            OutlinedButton(
              onPressed: _busy ? null : () => _run(enable: false),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: Text(s.disableBiometricLogin),
            ),
        ],
      ),
    );
  }

  Future<void> _run({required bool enable}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final auth = context.read<AuthController>();
    final s = context.s;
    try {
      if (enable) {
        await auth.enableBiometric(reason: s.biometricPromptEnable, cancelLabel: s.cancel);
        if (mounted) showAppMessage(context, s.biometricEnabled);
      } else {
        await auth.disableBiometric(reason: s.biometricPromptDisable, cancelLabel: s.cancel);
        if (mounted) showAppMessage(context, s.biometricDisabled);
      }
    } catch (error) {
      if (mounted) showAppMessage(context, messageFor(s, error), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
