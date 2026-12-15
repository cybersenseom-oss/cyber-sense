import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/extensions/context_x.dart';
import '../../core/utils/english_text.dart';
import '../../core/utils/gmail_address.dart';
import '../../core/utils/messages.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/cs_controls.dart';
import '../../core/widgets/cs_layout.dart';
import '../../state/auth_controller.dart';
import '../../state/settings_controller.dart';
import 'auth_chrome.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _remember = false;
  bool _loading = false;
  bool _hidePassword = true;
  late final AnimationController _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  late final Animation<double> _fade = CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsController>();
    if (settings.rememberedEmail != null) settings.setRememberedEmail(null);
    _enter.forward();
  }

  @override
  void dispose() {
    _enter.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final validators = AppValidators(s);
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    TextStyle type(double size, FontWeight weight, Color color, {double height = 1.25, double letterSpacing = 0}) {
      return TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: letterSpacing);
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: MintColors.background),
      child: Theme(
        data: mintFormTheme(Theme.of(context)),
        child: Scaffold(
          backgroundColor: MintColors.background,
          resizeToAvoidBottomInset: true,
          body: Stack(
            children: [
              const Positioned.fill(child: CustomPaint(painter: _LoginFieldPainter())),
              SafeArea(
                child: FadeTransition(
                  opacity: _fade,
                  child: Column(
                    children: [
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
                      Expanded(
                        child: Form(
                          key: _form,
                          child: ListView(
                            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                            children: [
                              const Center(child: ShieldEyeMark(size: 100)),
                              const SizedBox(height: 10),
                              Text(
                                'Cyber Sense',
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: type(22, FontWeight.w700, MintColors.navy, height: 1.1, letterSpacing: -0.2),
                              ),
                              const SizedBox(height: 26),
                              Text(
                                s.loginHeading,
                                textAlign: TextAlign.start,
                                softWrap: true,
                                style: type(28, FontWeight.w700, MintColors.navy, height: 1.15, letterSpacing: -0.3),
                              ),
                              const SizedBox(height: 22),
                              // Match Create Account email field exactly (floating label + fixed domain).
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: CsTextField(
                                  controller: _email,
                                  label: s.email,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                  validator: (value) => validators.email(gmailAddress(value)),
                                  prefix: const Icon(Icons.mail_outline),
                                  suffixText: accountEmailDomain,
                                  suffixStyle: const TextStyle(color: MintColors.navy, fontWeight: FontWeight.w600),
                                  inputFormatters: [const GmailLocalFormatter(), englishGmailLocalFormatter],
                                  autocorrect: false,
                                  enableSuggestions: false,
                                ),
                              ),
                              const SizedBox(height: 14),
                              _MintInput(
                                controller: _password,
                                hint: s.password,
                                fontFamily: family,
                                icon: Icons.lock_outline_rounded,
                                obscure: _hidePassword,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.password],
                                validator: validators.loginPassword,
                                inputFormatters: [englishPasswordFormatter],
                                onSubmitted: (_) => _submit(),
                                suffix: IconButton(
                                  tooltip: _hidePassword ? s.showPassword : s.hidePassword,
                                  onPressed: () => setState(() => _hidePassword = !_hidePassword),
                                  icon: Icon(
                                    _hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                    color: MintColors.secondary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: Checkbox(
                                      value: _remember,
                                      visualDensity: VisualDensity.compact,
                                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      onChanged: _loading ? null : (value) => setState(() => _remember = value ?? false),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      s.rememberMe,
                                      textAlign: TextAlign.start,
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                      style: type(16, FontWeight.w400, MintColors.navy, height: 1.2),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Align(
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: TextButton(
                                        onPressed: _loading ? null : () => context.push('/forgot-password'),
                                        style: TextButton.styleFrom(
                                          foregroundColor: MintColors.teal,
                                          padding: const EdgeInsets.symmetric(horizontal: 2),
                                          minimumSize: Size.zero,
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: Text(
                                          s.forgotPassword,
                                          textAlign: TextAlign.end,
                                          maxLines: 1,
                                          softWrap: false,
                                          overflow: TextOverflow.ellipsis,
                                          style: type(16, FontWeight.w400, MintColors.teal, height: 1.2),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              MintButton(
                                label: s.loginButton,
                                height: 72,
                                arrow: true,
                                loading: _loading,
                                gradient: const LinearGradient(colors: [MintColors.bright, MintColors.teal, MintColors.deep]),
                                labelStyle: type(20, FontWeight.w600, Colors.white, height: 1.1),
                                onPressed: _submit,
                              ),
                              const SizedBox(height: 22),
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    s.dontHaveAccount,
                                    textAlign: TextAlign.center,
                                    softWrap: true,
                                    style: type(17, FontWeight.w400, MintColors.secondary, height: 1.2),
                                  ),
                                  TextButton(
                                    onPressed: _loading ? null : () => context.push('/signup'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: MintColors.teal,
                                      padding: const EdgeInsets.symmetric(horizontal: 6),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      s.signUpHere,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                      style: type(17, FontWeight.w600, MintColors.teal, height: 1.2),
                                    ),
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
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_loading || !_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await context.read<AuthController>().login(
            email: gmailAddress(_email.text),
            password: _password.text,
            rememberMe: _remember,
          );
      if (mounted) context.push('/otp');
    } catch (error) {
      if (mounted) showAppMessage(context, messageFor(context.s, error), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

class _MintInput extends StatelessWidget {
  const _MintInput({
    required this.controller,
    required this.hint,
    required this.icon,
    this.fontFamily,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.obscure = false,
    this.suffix,
    this.onSubmitted,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final String? fontFamily;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscure;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(20));
    const border = OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: Color(0xFFE1EEEE)));
    final lockSmart = suffix != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [BoxShadow(color: const Color(0xFF159F9F).withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        obscureText: obscure,
        autocorrect: !lockSmart,
        enableSuggestions: !lockSmart,
        smartDashesType: lockSmart ? SmartDashesType.disabled : SmartDashesType.enabled,
        smartQuotesType: lockSmart ? SmartQuotesType.disabled : SmartQuotesType.enabled,
        autofillHints: autofillHints,
        inputFormatters: inputFormatters,
        onFieldSubmitted: onSubmitted,
        textAlign: TextAlign.start,
        style: TextStyle(fontFamily: fontFamily, color: MintColors.navy, fontWeight: FontWeight.w500, fontSize: 17, height: 1.2),
        decoration: InputDecoration(
          hintText: hint,
          hintMaxLines: 1,
          hintStyle: TextStyle(fontFamily: fontFamily, color: MintColors.secondary, fontWeight: FontWeight.w400, fontSize: 17, height: 1.2),
          prefixIcon: Icon(icon, color: MintColors.secondary),
          suffixIcon: suffix,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(borderSide: const BorderSide(color: MintColors.teal, width: 1.4)),
          errorBorder: border.copyWith(borderSide: const BorderSide(color: Color(0xFFD14343))),
          focusedErrorBorder: border.copyWith(borderSide: const BorderSide(color: Color(0xFFD14343), width: 1.4)),
        ),
      ),
    );
  }
}

class _LoginFieldPainter extends CustomPainter {
  const _LoginFieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF5FBFC), Color(0xFFEAF8F7)],
        ).createShader(rect),
    );
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [const Color(0xFFDDF5F3).withValues(alpha: 0.95), const Color(0xFFDDF5F3).withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: Offset(size.width * 1.05, -size.height * 0.02), radius: size.width * 0.62));
    canvas.drawCircle(Offset(size.width * 1.05, -size.height * 0.02), size.width * 0.62, glow);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFB7E0DD);
    canvas.drawArc(Rect.fromCircle(center: Offset(size.width * 1.15, size.height * 0.02), radius: size.width * 0.55), 1.6, 1.3, false, line);
    canvas.drawArc(Rect.fromCircle(center: Offset(size.width * 1.2, size.height * 0.06), radius: size.width * 0.72), 1.7, 1.15, false, line..color = const Color(0xFFD3EEEC));
    canvas.drawArc(Rect.fromCircle(center: Offset(-size.width * 0.15, size.height * 0.92), radius: size.width * 0.42), 5.2, 1.2, false, line..color = const Color(0xFFC3E6E4));

    void dot(double x, double y) {
      final at = Offset(size.width * x, size.height * y);
      canvas.drawCircle(at, 7, Paint()..color = const Color(0xFFD5F3F1));
      canvas.drawCircle(at, 3, Paint()..color = const Color(0xFF2AA2B0));
    }

    dot(0.78, 0.08);
    dot(0.12, 0.9);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
