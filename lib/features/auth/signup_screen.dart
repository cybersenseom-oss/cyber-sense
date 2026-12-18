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
    final dark = context.isDark;
    final ink = dark ? const Color(0xFFF7FFFE) : MintColors.navy;
    final muted = dark ? const Color(0xFFD7F5F2) : MintColors.secondary;
    final link = dark ? const Color(0xFFF7FFFE) : MintColors.teal;
    final fieldFill = dark ? const Color(0xFF1A8F8A) : Colors.white;
    final fieldBorder = dark ? const Color(0xFFB7EFE8) : const Color(0xFFE3EFED);
    final fieldShape = OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: fieldBorder));
    final formTheme = dark
        ? Theme.of(context).copyWith(
            inputDecorationTheme: Theme.of(context).inputDecorationTheme.copyWith(
              filled: true,
              fillColor: fieldFill,
              border: fieldShape,
              enabledBorder: fieldShape,
              focusedBorder: fieldShape.copyWith(borderSide: const BorderSide(color: Color(0xFFF7FFFE), width: 1.4)),
            ),
          )
        : mintFormTheme(Theme.of(context));
    return Theme(
      data: formTheme,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark
          ? SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: const Color(0xFF0E6B73))
          : SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: MintColors.background),
      child: Scaffold(
        backgroundColor: dark ? const Color(0xFF0E6B73) : MintColors.background,
        body: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _SignupFieldPainter(dark: dark))),
            SafeArea(
              child: Column(
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: IconButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/login');
                        }
                      },
                      icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: ink),
                    ),
                  ),
                  Expanded(
                    child: Form(
        key: _form,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          children: [
            const Center(child: TealMark(size: 54)),
            const SizedBox(height: 10),
            Text('Cyber Sense', textAlign: TextAlign.center, style: context.text.titleLarge?.copyWith(color: ink, fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            Text(s.createAccount, style: context.text.headlineSmall?.copyWith(color: ink, fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),
            CsTextField(
              key: const Key('signup_first_name'),
              controller: _firstName,
              label: s.firstName,
              textInputAction: TextInputAction.next,
              validator: validators.name,
              textColor: ink,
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
              textColor: ink,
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
                suffixStyle: context.fieldStyle(color: ink),
                textColor: ink,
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
            PasswordRules(
              password: _password.text,
              visible: _passwordFocus.hasFocus,
              passColor: dark ? const Color(0xFF6EE7B7) : null,
              failColor: dark ? const Color(0xFFFCA5A5) : null,
            ),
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
              decoration: BoxDecoration(
                color: fieldFill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: fieldBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: MintColors.teal, size: 18),
                  const SizedBox(width: 10),
                  Expanded(child: Text(s.whatsappOtpNote, style: context.text.bodySmall?.copyWith(color: muted, height: 1.35))),
                ],
              ),
            ),
            const SizedBox(height: 18),
            MintButton(label: s.signUpButton, loading: _loading, arrow: true, onPressed: _submit),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(child: Text(s.alreadyHaveAccount, style: context.text.bodyMedium?.copyWith(color: muted))),
                TextButton(
                  onPressed: () => context.go('/login'),
                  style: TextButton.styleFrom(foregroundColor: link),
                  child: Text(s.signInHere, style: TextStyle(color: link, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ],
        ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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

class _SignupFieldPainter extends CustomPainter {
  const _SignupFieldPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final top = dark ? const Color(0xFF128A84) : const Color(0xFFF5FBFC);
    final bottom = dark ? const Color(0xFF0C5E62) : const Color(0xFFEAF8F7);
    final blob = dark ? const Color(0xFF3DCFC6) : const Color(0xFFDDF5F3);
    final mist = dark ? const Color(0xFF1A9A94) : const Color(0xFFB7E6E4);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bottom]).createShader(rect),
    );
    canvas.drawCircle(Offset(-size.width * 0.16, -size.width * 0.02), size.width * 0.58, Paint()..color = blob.withValues(alpha: 0.9));
    canvas.drawCircle(Offset(size.width * 1.05, size.height * 0.18), size.width * 0.32, Paint()..color = mist);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = (dark ? const Color(0xFFD8FFF8) : const Color(0xFFB7E0DD));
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
  }

  @override
  bool shouldRepaint(covariant _SignupFieldPainter oldDelegate) => oldDelegate.dark != dark;
}

