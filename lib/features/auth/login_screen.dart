import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/biometric/biometric_policy.dart';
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

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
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
    WidgetsBinding.instance.addObserver(this);
    final settings = context.read<SettingsController>();
    if (settings.rememberedEmail != null) settings.setRememberedEmail(null);
    _enter.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthController>().refreshBiometricStatus();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _enter.dispose();
    _email.dispose();
    _password.dispose();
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
    final validators = AppValidators(s);
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    TextStyle type(double size, FontWeight weight, Color color, {double height = 1.25, double letterSpacing = 0}) {
      return TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: letterSpacing);
    }
    final dark = context.isDark;
    final ink = dark ? const Color(0xFFF7FFFE) : MintColors.navy;
    final muted = dark ? const Color(0xFFD7F5F2) : MintColors.secondary;
    final link = dark ? const Color(0xFFF7FFFE) : MintColors.teal;
    final fieldFill = dark ? const Color(0xFF1A8F8A) : Colors.white;
    final fieldBorder = dark ? const Color(0xFFB7EFE8) : const Color(0xFFE1EEEE);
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
          resizeToAvoidBottomInset: true,
          body: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _LoginFieldPainter(dark: dark))),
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
                          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: ink),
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
                                style: type(22, FontWeight.w700, ink, height: 1.1, letterSpacing: -0.2),
                              ),
                              const SizedBox(height: 26),
                              Text(
                                s.loginHeading,
                                textAlign: TextAlign.start,
                                softWrap: true,
                                style: type(28, FontWeight.w700, ink, height: 1.15, letterSpacing: -0.3),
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
                                  suffixStyle: context.fieldStyle(color: ink),
                                  textColor: ink,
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
                                    color: muted,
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
                                      style: type(16, FontWeight.w400, ink, height: 1.2),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Align(
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: TextButton(
                                        onPressed: _loading ? null : () => context.push('/forgot-password'),
                                        style: TextButton.styleFrom(
                                          foregroundColor: link,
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
                                          style: type(16, FontWeight.w400, link, height: 1.2),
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
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  Expanded(child: Divider(color: muted.withValues(alpha: 0.45), thickness: 1)),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                    child: Text(s.orDivider, style: type(15, FontWeight.w500, muted, height: 1)),
                                  ),
                                  Expanded(child: Divider(color: muted.withValues(alpha: 0.45), thickness: 1)),
                                ],
                              ),
                              const SizedBox(height: 16),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: dark ? const Color(0xFF167E79) : Colors.white,
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(color: fieldBorder),
                                ),
                                child: SizedBox(
                                  height: 54,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: _BiometricChoice(
                                          icon: Icons.fingerprint,
                                          label: s.useFingerprint,
                                          color: link,
                                          onPressed: _loading ? null : () => _biometric(BiometricKind.fingerprint),
                                        ),
                                      ),
                                      Container(width: 1, height: 26, color: fieldBorder),
                                      Expanded(
                                        child: _BiometricChoice(
                                          icon: Icons.face_retouching_natural,
                                          label: s.useFaceId,
                                          color: link,
                                          onPressed: _loading ? null : () => _biometric(BiometricKind.face),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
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
                                    style: type(17, FontWeight.w400, muted, height: 1.2),
                                  ),
                                  TextButton(
                                    onPressed: _loading ? null : () => context.push('/signup'),
                                      style: TextButton.styleFrom(
                                      foregroundColor: link,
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
                                      style: type(17, FontWeight.w600, link, height: 1.2),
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

  Future<void> _biometric(BiometricKind kind) async {
    if (_loading) return;
    final auth = context.read<AuthController>();
    final s = context.s;
    if (!auth.biometricEnabled) {
      showAppMessage(context, s.biometricTurnOnFirst, error: true);
      return;
    }
    if (auth.biometricReadiness == BiometricReadiness.notEnrolled) {
      showAppMessage(context, s.biometricNotEnrolled, error: true);
      return;
    }
    if (auth.biometricReadiness != BiometricReadiness.ready || auth.biometricKind != kind) {
      showAppMessage(context, s.biometricUnavailable, error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await auth.signInWithBiometric(reason: s.biometricPromptSignIn, cancelLabel: s.cancel);
    } catch (error) {
      if (mounted) showAppMessage(context, messageFor(s, error), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

class _BiometricChoice extends StatelessWidget {
  const _BiometricChoice({required this.icon, required this.label, required this.color, required this.onPressed});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: color, size: 22),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w600, height: 1.1),
      ),
    );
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
    final dark = context.isDark;
    const radius = BorderRadius.all(Radius.circular(20));
    final border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: dark ? const Color(0xFFB7EFE8) : const Color(0xFFE1EEEE)),
    );
    final lockSmart = suffix != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [BoxShadow(color: const Color(0xFF159F9F).withValues(alpha: dark ? 0.18 : 0.06), blurRadius: 14, offset: const Offset(0, 6))],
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
        cursorColor: MintColors.teal,
        style: context.fieldStyle(size: 17, color: dark ? const Color(0xFFF7FFFE) : MintColors.navy),
        decoration: InputDecoration(
          hintText: hint,
          hintMaxLines: 1,
          hintStyle: TextStyle(fontFamily: fontFamily, color: dark ? const Color(0xFFD7F5F2) : MintColors.secondary, fontWeight: FontWeight.w400, fontSize: 17, height: 1.2),
          prefixIcon: Icon(icon, color: dark ? const Color(0xFFD7F5F2) : MintColors.secondary),
          suffixIcon: suffix,
          filled: true,
          fillColor: dark ? const Color(0xFF1A8F8A) : Colors.white,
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
  const _LoginFieldPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final top = dark ? const Color(0xFF128A84) : const Color(0xFFF5FBFC);
    final bottom = dark ? const Color(0xFF0C5E62) : const Color(0xFFEAF8F7);
    final glowColor = dark ? const Color(0xFF3DCFC6) : const Color(0xFFDDF5F3);
    final lineColor = dark ? const Color(0xFFD8FFF8) : const Color(0xFFB7E0DD);
    final lineSoft = dark ? const Color(0xFFB7F0EA) : const Color(0xFFD3EEEC);
    final lineLow = dark ? const Color(0xFF8FE0D8) : const Color(0xFFC3E6E4);
    final halo = dark ? const Color(0xFFD5F7F3) : const Color(0xFFD5F3F1);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ).createShader(rect),
    );
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [glowColor.withValues(alpha: 0.95), glowColor.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: Offset(size.width * 1.05, -size.height * 0.02), radius: size.width * 0.62));
    canvas.drawCircle(Offset(size.width * 1.05, -size.height * 0.02), size.width * 0.62, glow);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..color = lineColor;
    canvas.drawArc(Rect.fromCircle(center: Offset(size.width * 1.15, size.height * 0.02), radius: size.width * 0.55), 1.6, 1.3, false, line);
    canvas.drawArc(Rect.fromCircle(center: Offset(size.width * 1.2, size.height * 0.06), radius: size.width * 0.72), 1.7, 1.15, false, line..color = lineSoft);
    canvas.drawArc(Rect.fromCircle(center: Offset(-size.width * 0.15, size.height * 0.92), radius: size.width * 0.42), 5.2, 1.2, false, line..color = lineLow);

    void dot(double x, double y) {
      final at = Offset(size.width * x, size.height * y);
      canvas.drawCircle(at, 7, Paint()..color = halo);
      canvas.drawCircle(at, 3, Paint()..color = const Color(0xFF2AA2B0));
    }

    dot(0.78, 0.08);
    dot(0.12, 0.9);
  }

  @override
  bool shouldRepaint(covariant _LoginFieldPainter oldDelegate) => oldDelegate.dark != dark;
}
