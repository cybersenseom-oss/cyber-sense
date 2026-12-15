import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/country_codes.dart';
import '../../core/extensions/context_x.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/messages.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/cs_controls.dart';
import '../../core/widgets/password_rules.dart';
import '../../core/widgets/cs_layout.dart';
import '../../state/auth_controller.dart';
import 'auth_chrome.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final CountryDial _oman = countries.firstWhere((item) => item.iso == 'OM');
  bool _loading = false;
  bool _phoneSubmitted = false;
  bool _appliedPhone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_appliedPhone) return;
    final phone = GoRouterState.of(context).uri.queryParameters['phone'] ?? '';
    if (phone.isNotEmpty && _phone.text.isEmpty) {
      _phone.text = phone;
    }
    _appliedPhone = true;
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final validators = AppValidators(s);
    return MintPage(
      back: true,
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          children: [
            const MintBrand(mark: 84),
            const SizedBox(height: 28),
            Text(s.forgotPasswordTitle, style: context.text.headlineSmall?.copyWith(color: MintColors.navy, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(s.forgotPasswordDesc, style: context.text.bodyMedium?.copyWith(color: MintColors.secondary, height: 1.35)),
            const SizedBox(height: 22),
            PhoneField(
              controller: _phone,
              country: _oman,
              selectable: false,
              compact: true,
              maxLength: 8,
              digitsOnly: true,
              validator: (value) => validators.omanPhone(value, strict: _phoneSubmitted),
              autovalidateMode: AutovalidateMode.onUserInteraction,
              errorStyle: const TextStyle(color: Color(0xFFD14343), fontSize: 13, fontWeight: FontWeight.w600, height: 1.3),
              helper: s.validationOmanPhone,
            ),
            const SizedBox(height: 22),
            MintButton(label: s.sendResetCode, loading: _loading, arrow: true, onPressed: _submit),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    _phoneSubmitted = true;
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await context.read<AuthController>().forgotPassword(countryCode: _oman.dial, phone: _phone.text);
      if (mounted) context.push('/otp');
    } catch (error) {
      if (mounted) showAppMessage(context, messageFor(context.s, error), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _password.addListener(_refresh);
    _passwordFocus.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      if (context.read<AuthController>().resetToken == null) {
        context.go('/forgot-password');
      }
    });
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _password.removeListener(_refresh);
    _passwordFocus.removeListener(_refresh);
    _passwordFocus.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final validators = AppValidators(s);
    return MintPage(
      back: true,
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          children: [
            const MintBrand(mark: 72),
            const SizedBox(height: 24),
            Text(s.createNewPassword, style: context.text.headlineSmall?.copyWith(color: MintColors.navy, fontWeight: FontWeight.w700)),
            const SizedBox(height: 22),
            PasswordField(
              controller: _password,
              label: s.newPassword,
              validator: validators.password,
              textInputAction: TextInputAction.next,
              prefix: const Icon(Icons.lock_outline),
              focusNode: _passwordFocus,
              autovalidateMode: AutovalidateMode.onUserInteraction,
            ),
            PasswordRules(password: _password.text, visible: _passwordFocus.hasFocus),
            const SizedBox(height: 14),
            PasswordField(
              controller: _confirm,
              label: s.confirmNewPassword,
              textInputAction: TextInputAction.done,
              validator: (value) => validators.confirmPassword(value, _password.text),
              prefix: const Icon(Icons.lock_outline),
              autovalidateMode: AutovalidateMode.onUserInteraction,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 18),
            MintButton(label: s.resetPassword, loading: _loading, arrow: true, onPressed: _submit),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthController>();
    if (auth.resetToken == null) {
      context.go('/forgot-password');
      return;
    }
    setState(() => _loading = true);
    try {
      await auth.resetPassword(_password.text);
      if (!mounted) return;
      showAppMessage(context, context.s.passwordResetSuccess);
      context.go('/login');
      auth.finishReset();
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'OTP_EXPIRED' || error.code == 'RESET_ALREADY_USED') {
        final alreadyUsed = error.code == 'RESET_ALREADY_USED';
        showAppMessage(context, alreadyUsed ? context.s.resetAlreadyUsed : context.s.resetStepExpired, error: !alreadyUsed);
        context.go(alreadyUsed ? '/login' : '/forgot-password');
        auth.finishReset();
        return;
      }
      showAppMessage(context, messageFor(context.s, error), error: true);
    } catch (error) {
      if (mounted) showAppMessage(context, messageFor(context.s, error), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
