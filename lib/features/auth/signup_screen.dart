import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/country_codes.dart';
import '../../core/extensions/context_x.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/english_text.dart';
import '../../core/utils/gmail_address.dart';
import '../../core/utils/messages.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/cs_controls.dart';
import '../../core/widgets/password_rules.dart';
import '../../core/widgets/cs_layout.dart';
import '../../state/auth_controller.dart';
import 'auth_chrome.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _passwordFocus = FocusNode();
  final CountryDial _oman = countries.firstWhere((item) => item.iso == 'OM');
  bool _loading = false;
  bool _phoneSubmitted = false;

  @override
  void initState() {
    super.initState();
    _passwordFocus.addListener(_refresh);
    _password.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _password.removeListener(_refresh);
    _passwordFocus.removeListener(_refresh);
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    _passwordFocus.dispose();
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
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          children: [
            const MintBrand(mark: 54),
            const SizedBox(height: 18),
            Text(s.createAccount, style: context.text.headlineSmall?.copyWith(color: MintColors.navy, fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),
            CsTextField(
              key: const Key('signup_first_name'),
              controller: _firstName,
              label: s.firstName,
              textInputAction: TextInputAction.next,
              validator: validators.name,
              prefix: const Icon(Icons.person_outline),
              inputFormatters: [englishNameFormatter, LengthLimitingTextInputFormatter(39)],
            ),
            const SizedBox(height: 12),
            CsTextField(
              key: const Key('signup_last_name'),
              controller: _lastName,
              label: s.lastName,
              textInputAction: TextInputAction.next,
              validator: validators.name,
              prefix: const Icon(Icons.badge_outlined),
              inputFormatters: [englishNameFormatter, LengthLimitingTextInputFormatter(39)],
            ),
            const SizedBox(height: 12),
            Directionality(
              textDirection: TextDirection.ltr,
              child: CsTextField(
                key: const Key('signup_email'),
                controller: _email,
                label: s.email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: (value) => validators.email(gmailAddress(value)),
                prefix: const Icon(Icons.mail_outline),
                suffixText: accountEmailDomain,
                suffixStyle: const TextStyle(color: MintColors.navy, fontWeight: FontWeight.w600),
                inputFormatters: [const GmailLocalFormatter(), englishGmailLocalFormatter],
              ),
            ),
            const SizedBox(height: 12),
            PhoneField(
              key: const Key('signup_phone'),
              controller: _phone,
              country: _oman,
              selectable: false,
              validator: (value) => validators.omanPhone(value, strict: _phoneSubmitted),
              compact: true,
              maxLength: 8,
              digitsOnly: true,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              errorStyle: const TextStyle(color: Color(0xFFD14343), fontSize: 13, fontWeight: FontWeight.w600, height: 1.3),
              helper: s.validationOmanPhone,
            ),
            const SizedBox(height: 12),
            PasswordField(
              key: const Key('signup_password'),
              controller: _password,
              focusNode: _passwordFocus,
              label: s.password,
              textInputAction: TextInputAction.next,
              validator: validators.password,
              prefix: const Icon(Icons.lock_outline),
              autovalidateMode: AutovalidateMode.onUserInteraction,
              inputFormatters: [englishPasswordFormatter],
            ),
            PasswordRules(password: _password.text, visible: _passwordFocus.hasFocus),
            const SizedBox(height: 12),
            PasswordField(
              key: const Key('signup_confirm'),
              controller: _confirm,
              label: s.confirmPassword,
              textInputAction: TextInputAction.done,
              validator: (value) => validators.confirmPassword(value, _password.text),
              prefix: const Icon(Icons.lock_outline),
              inputFormatters: [englishPasswordFormatter],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE3EFED))),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: MintColors.teal, size: 18),
                  const SizedBox(width: 10),
                  Expanded(child: Text(s.whatsappOtpNote, style: context.text.bodySmall?.copyWith(color: MintColors.secondary, height: 1.35))),
                ],
              ),
            ),
            const SizedBox(height: 18),
            MintButton(label: s.signUpButton, loading: _loading, arrow: true, onPressed: _submit),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(child: Text(s.alreadyHaveAccount, style: context.text.bodyMedium?.copyWith(color: MintColors.secondary))),
                TextButton(
                  onPressed: () => context.go('/login'),
                  style: TextButton.styleFrom(foregroundColor: MintColors.teal),
                  child: Text(s.signInHere),
                ),
              ],
            ),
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
      await context.read<AuthController>().register(
            fullName: '${_firstName.text.trim()} ${_lastName.text.trim()}',
            email: gmailAddress(_email.text),
            countryCode: _oman.dial,
            phone: _phone.text,
            password: _password.text,
          );
      if (mounted) context.push('/otp');
    } catch (error) {
      debugPrint('signup failed: $error');
      if (!mounted) return;
      showAppMessage(context, messageFor(context.s, error), error: true);
      if (error is ApiException && error.code == 'PHONE_IN_USE') {
        final phone = _phone.text.trim();
        context.go(phone.isEmpty ? '/forgot-password' : '/forgot-password?phone=$phone');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

