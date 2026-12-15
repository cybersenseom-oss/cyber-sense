import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/extensions/context_x.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/messages.dart';
import '../../core/utils/phone.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/cs_controls.dart';
import '../../core/widgets/cs_layout.dart';
import '../../state/auth_controller.dart';
import 'auth_chrome.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> with TickerProviderStateMixin {
  final _code = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  int _expires = 60;
  int _lockout = 0;
  int _attempts = 3;
  int _resendsLeft = 3;
  bool _loading = false;
  bool _resending = false;
  bool _invalid = false;
  bool _expired = false;
  bool _open = true;
  late final AnimationController _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  late final AnimationController _rings = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat();
  late final Animation<double> _fade = CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    final challenge = context.read<AuthController>().pendingChallenge;
    _expires = _cap(challenge?.expiresIn, 60);
    _attempts = _cap(challenge?.attemptsLeft, 3);
    _resendsLeft = _cap(challenge?.remainingResends, 3);
    _lockout = challenge?.lockoutSeconds ?? 0;
    if (_lockout < 0) _lockout = 0;
    if (_lockout > 900) _lockout = 900;
    _start();
    _syncFromServer();
    _enter.forward();
    _code.addListener(_refresh);
    _focus.addListener(_refresh);
  }

  Future<void> _syncFromServer() async {
    try {
      await context.read<AuthController>().refreshOtpStatus();
    } catch (_) {
      return;
    }
    if (!_open || !mounted) return;
    final challenge = context.read<AuthController>().pendingChallenge;
    setState(() {
      _expires = _cap(challenge?.expiresIn, 60);
      _attempts = _cap(challenge?.attemptsLeft, 3);
      _resendsLeft = _cap(challenge?.remainingResends, 3);
      _lockout = challenge?.lockoutSeconds ?? 0;
      if (_lockout < 0) _lockout = 0;
      if (_lockout > 900) _lockout = 900;
      if (_expires == 0) _expired = true;
    });
  }

  void _refresh() {
    if (!_open || !mounted) return;
    setState(() {});
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_open || !mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_expires > 60) _expires = 60;
        if (_attempts > 3) _attempts = 3;
        if (_resendsLeft > 3) _resendsLeft = 3;
        if (_expires > 0) _expires -= 1;
        if (_lockout > 0) _lockout -= 1;
        if (_expires == 0) _expired = true;
      });
    });
  }

  @override
  void dispose() {
    _open = false;
    _timer?.cancel();
    _code.removeListener(_refresh);
    _focus.removeListener(_refresh);
    _enter.dispose();
    _rings.dispose();
    _focus.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final challenge = context.watch<AuthController>().pendingChallenge;
    if (challenge == null) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: MintColors.background),
      child: Scaffold(
        backgroundColor: MintColors.background,
        resizeToAvoidBottomInset: true,
        body: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _OtpFieldPainter())),
            SafeArea(
              child: FadeTransition(
                opacity: _fade,
                child: Column(
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: IconButton(
                        onPressed: _back,
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: MintColors.navy),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(28, 4, 28, 24),
                        children: [
                          const Center(child: ShieldEyeMark(size: 64)),
                          const SizedBox(height: 6),
                          Text(
                            'Cyber Sense',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontFamily: family, color: MintColors.navy, fontWeight: FontWeight.w700, fontSize: 20, height: 1.1),
                          ),
                          const SizedBox(height: 26),
                          Center(
                            child: ScaleTransition(
                              scale: Tween<double>(begin: 0.92, end: 1).animate(_fade),
                              child: SizedBox(
                                width: 132,
                                height: 132,
                                child: AnimatedBuilder(
                                  animation: _rings,
                                  builder: (context, child) => CustomPaint(painter: _RingPainter(_rings.value), child: child),
                                  child: Center(
                                    child: Container(
                                      width: 74,
                                      height: 74,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [BoxShadow(color: const Color(0xFF25D366).withValues(alpha: 0.16), blurRadius: 16)],
                                      ),
                                      child: const CustomPaint(painter: _WhatsAppMarkPainter()),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              s.otpWhatsappTitle,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              style: TextStyle(fontFamily: family, color: MintColors.navy, fontWeight: FontWeight.w800, fontSize: 22, height: 1.15, letterSpacing: -0.3),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 280),
                              child: Text(
                                s.otpWhatsappBody,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontFamily: family, color: MintColors.secondary, fontWeight: FontWeight.w400, fontSize: 15, height: 1.4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            arabic ? toArabicDigits(challenge.maskedPhone) : challenge.maskedPhone,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontFamily: family, color: MintColors.navy, fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _lockout > 0
                                ? s.otpLockoutLeft(_lockout)
                                : _expires > 0
                                    ? s.otpExpiresIn(_expires)
                                    : s.otpExpired,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontFamily: family, color: _expired || _lockout > 0 ? const Color(0xFF991B1B) : MintColors.secondary, fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          const SizedBox(height: 14),
                          _OtpBoxes(
                            controller: _code,
                            focusNode: _focus,
                            arabic: arabic,
                            invalid: _invalid,
                            rings: _rings,
                            onChanged: (_) {
                              if (_invalid && _open) setState(() => _invalid = false);
                            },
                          ),
                          if (_invalid) ...[
                            const SizedBox(height: 8),
                            Text(
                              s.validationOtp,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontFamily: family, color: const Color(0xFFD14343), fontWeight: FontWeight.w600, fontSize: 13, height: 1.3),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(s.attemptsLeft(_attempts), textAlign: TextAlign.center, style: TextStyle(fontFamily: family, color: MintColors.secondary, fontSize: 13)),
                          Text(s.otpResendsLeft(_resendsLeft), textAlign: TextAlign.center, style: TextStyle(fontFamily: family, color: MintColors.secondary, fontSize: 13)),
                          const SizedBox(height: 12),
                          InfoBanner(message: s.otpDoNotShare),
                          const SizedBox(height: 20),
                          MintButton(
                            label: s.verifyOtp,
                            height: 54,
                            arrow: true,
                            loading: _loading,
                            gradient: const LinearGradient(colors: [MintColors.bright, MintColors.teal, MintColors.deep]),
                            labelStyle: TextStyle(fontFamily: family, color: Colors.white, fontWeight: FontWeight.w600, fontSize: 17, height: 1.1),
                            onPressed: _loading || _lockout > 0 || digitsOnly(_code.text).length != 6 ? null : _verify,
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                s.didntGetCode,
                                textAlign: TextAlign.center,
                                  style: TextStyle(fontFamily: family, color: MintColors.secondary, fontWeight: FontWeight.w400, fontSize: 14, height: 1.2),
                              ),
                              TextButton(
                                onPressed: _resending || _loading || _lockout > 0 || _resendsLeft <= 0 ? null : _resend,
                                style: TextButton.styleFrom(
                                  foregroundColor: MintColors.teal,
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  _resendsLeft <= 0 ? s.otpResendLimit : s.resendShort,
                                  style: TextStyle(
                                    fontFamily: family,
                                    color: _lockout > 0 || _resendsLeft <= 0 ? MintColors.secondary : MintColors.teal,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go('/welcome');
  }

  Future<void> _verify() async {
    if (_loading) return;
    final code = digitsOnly(_code.text);
    if (code.length != 6) {
      setState(() => _invalid = true);
      return;
    }
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthController>();
      final purpose = auth.pendingChallenge?.purpose;
      await auth.verifyOtp(code);
      if (!mounted) return;
      if (purpose == 'reset') context.go('/reset-password');
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException) {
        setState(() {
          if (error.attemptsLeft != null) _attempts = error.attemptsLeft!;
          if (error.remainingResends != null) _resendsLeft = error.remainingResends!;
          if (error.code == 'OTP_LOCKED') _lockout = error.retryAfter ?? 900;
          if (error.code == 'OTP_EXPIRED') _expired = true;
        });
      }
      showAppMessage(context, messageFor(context.s, error), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    if (_resending || _lockout > 0 || _resendsLeft <= 0) return;
    setState(() => _resending = true);
    try {
      final next = await context.read<AuthController>().resend();
      if (!mounted) return;
      setState(() {
        _expires = _cap(next.expiresIn, 60);
        _attempts = _cap(next.attemptsLeft, 3);
        _resendsLeft = _cap(next.remainingResends, 3);
        _lockout = next.lockoutSeconds < 0 ? 0 : (next.lockoutSeconds > 900 ? 900 : next.lockoutSeconds);
        _expired = false;
        _invalid = false;
        _code.clear();
      });
      _start();
      showAppMessage(context, context.s.codeResent);
    } catch (error) {
      if (mounted) showAppMessage(context, messageFor(context.s, error), error: true);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }
}

class _OtpBoxes extends StatelessWidget {
  const _OtpBoxes({
    required this.controller,
    required this.focusNode,
    required this.arabic,
    required this.invalid,
    required this.rings,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool arabic;
  final bool invalid;
  final Animation<double> rings;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = constraints.maxWidth < 360 ? 6.0 : 10.0;
        final box = math.min(52.0, math.max(0.0, (constraints.maxWidth - gap * 5) / 6));
        final width = box * 6 + gap * 5;
        return SizedBox(
          height: box + 6,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: width,
                child: AnimatedBuilder(
                  animation: rings,
                  builder: (context, _) {
                    final digits = digitsOnly(controller.text);
                    final active = digits.length.clamp(0, 5);
                    return Row(
                      children: [
                        for (var i = 0; i < 6; i++) ...[
                          if (i > 0) SizedBox(width: gap),
                          _OtpCell(
                            size: box,
                            digit: i < digits.length ? (arabic ? toArabicDigits(digits[i]) : digits[i]) : '',
                            focused: focusNode.hasFocus && i == active && digits.length < 6,
                            filled: i < digits.length,
                            invalid: invalid,
                            showCursor: focusNode.hasFocus && i == active && digits.length < 6 && rings.value < 0.55,
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
              SizedBox(
                width: width,
                height: box,
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  showCursor: false,
                  enableSuggestions: false,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [LocaleDigitsFormatter(arabic: arabic, digitsOnly: true, maxLength: 6)],
                  style: const TextStyle(color: Colors.transparent, fontSize: 1),
                  cursorColor: Colors.transparent,
                  decoration: const InputDecoration(
                    counterText: '',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OtpCell extends StatelessWidget {
  const _OtpCell({
    required this.size,
    required this.digit,
    required this.focused,
    required this.filled,
    required this.invalid,
    required this.showCursor,
  });

  final double size;
  final String digit;
  final bool focused;
  final bool filled;
  final bool invalid;
  final bool showCursor;

  @override
  Widget build(BuildContext context) {
    final border = invalid
        ? const Color(0xFFD14343)
        : focused || filled
            ? MintColors.teal
            : const Color(0xFFD5E4E3);
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border, width: focused ? 1.4 : 1),
          boxShadow: [BoxShadow(color: const Color(0xFF159F9F).withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (digit.isNotEmpty)
              Text(digit, style: const TextStyle(color: MintColors.navy, fontWeight: FontWeight.w700, fontSize: 20, height: 1))
            else if (showCursor)
              Container(width: 1.6, height: size * 0.38, color: MintColors.teal)
            else
              Container(width: 1.4, height: size * 0.34, color: const Color(0xFFD5E0E4)),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final pulse = 0.5 + 0.5 * math.sin(progress * math.pi * 2);
    paint
      ..strokeWidth = 1
      ..color = const Color(0xFFD7F1EF).withValues(alpha: 0.95);
    canvas.drawCircle(center, size.width * 0.48, paint);
    paint.color = const Color(0xFFC9EBE8).withValues(alpha: 0.7 + pulse * 0.15);
    canvas.drawCircle(center, size.width * 0.40, paint);
    paint
      ..strokeWidth = 1.2
      ..color = const Color(0xFFB7E4E1).withValues(alpha: 0.45);
    canvas.drawCircle(center, size.width * 0.33, paint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) => oldDelegate.progress != progress;
}

int _cap(int? value, int limit) {
  final number = value ?? limit;
  if (number < 0) return 0;
  if (number > limit) return limit;
  return number;
}

final Path _whatsAppGlyph = _svgPath(
  'M17.472 14.382c-.297-.149-1.758-.867-2.03-.967-.273-.099-.471-.148-.67.15-.197.297-.767.966-.94 1.164-.173.199-.347.223-.644.075-.297-.15-1.255-.463-2.39-1.475-.883-.788-1.48-1.761-1.653-2.059-.173-.297-.018-.458.13-.606.134-.133.298-.347.446-.52.149-.174.198-.298.298-.497.099-.198.05-.371-.025-.52-.075-.149-.669-1.612-.916-2.207-.242-.579-.487-.5-.669-.51-.173-.008-.371-.01-.57-.01-.198 0-.52.074-.792.372-.272.297-1.04 1.016-1.04 2.479 0 1.462 1.065 2.875 1.213 3.074.149.198 2.096 3.2 5.077 4.487.709.306 1.262.489 1.694.625.712.227 1.36.195 1.871.118.571-.085 1.758-.719 2.006-1.413.248-.694.248-1.289.173-1.413-.074-.124-.272-.198-.57-.347m-5.421 7.403h-.004a9.87 9.87 0 01-5.031-1.378l-.361-.214-3.741.982.998-3.648-.235-.374a9.86 9.86 0 01-1.51-5.26c.001-5.45 4.436-9.884 9.888-9.884 2.64 0 5.122 1.03 6.988 2.898a9.825 9.825 0 012.893 6.994c-.003 5.45-4.437 9.884-9.885 9.884m8.413-18.297A11.815 11.815 0 0012.05 0C5.495 0 .16 5.335.157 11.892c0 2.096.547 4.142 1.588 5.945L.057 24l6.305-1.654a11.882 11.882 0 005.683 1.448h.005c6.554 0 11.89-5.335 11.893-11.893a11.821 11.821 0 00-3.48-8.413Z',
);

class _WhatsAppMarkPainter extends CustomPainter {
  const _WhatsAppMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const box = 24.0;
    final scale = size.shortestSide * 0.84 / box;
    canvas.save();
    canvas.translate((size.width - box * scale) / 2, (size.height - box * scale) / 2);
    canvas.scale(scale);
    canvas.drawPath(_whatsAppGlyph, Paint()..color = const Color(0xFF25D366));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Path _svgPath(String source) {
  final tokens = <String>[];
  final number = RegExp(r'[+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?');
  for (var index = 0; index < source.length;) {
    final character = source[index];
    if (character.trim().isEmpty || character == ',') {
      index++;
      continue;
    }
    if (RegExp(r'[A-Za-z]').hasMatch(character)) {
      tokens.add(character);
      index++;
      continue;
    }
    final match = number.matchAsPrefix(source, index);
    if (match == null) {
      index++;
      continue;
    }
    tokens.add(match.group(0)!);
    index = match.end;
  }

  final path = Path();
  var cursor = 0;
  String? command;
  var current = Offset.zero;
  var start = Offset.zero;

  double read() => double.parse(tokens[cursor++]);

  String readFlag() {
    final token = tokens[cursor];
    if (token.length == 1) {
      cursor++;
      return token;
    }
    tokens[cursor] = token.substring(1);
    return token[0];
  }

  void arc() {
    final radius = Radius.elliptical(read().abs(), read().abs());
    final rotation = read() * math.pi / 180;
    final large = readFlag() != '0';
    final clockwise = readFlag() != '0';
    final end = Offset(read(), read());
    path.relativeArcToPoint(end, radius: radius, rotation: rotation, largeArc: large, clockwise: clockwise);
    current += end;
  }

  while (cursor < tokens.length) {
    if (RegExp(r'^[A-Za-z]$').hasMatch(tokens[cursor])) command = tokens[cursor++];
    switch (command) {
      case 'M':
        current = Offset(read(), read());
        start = current;
        path.moveTo(current.dx, current.dy);
        command = 'L';
      case 'm':
        current += Offset(read(), read());
        start = current;
        path.moveTo(current.dx, current.dy);
        command = 'l';
      case 'L':
        current = Offset(read(), read());
        path.lineTo(current.dx, current.dy);
      case 'l':
        current += Offset(read(), read());
        path.lineTo(current.dx, current.dy);
      case 'H':
        current = Offset(read(), current.dy);
        path.lineTo(current.dx, current.dy);
      case 'h':
        current = Offset(current.dx + read(), current.dy);
        path.lineTo(current.dx, current.dy);
      case 'C':
        final first = Offset(read(), read());
        final second = Offset(read(), read());
        current = Offset(read(), read());
        path.cubicTo(first.dx, first.dy, second.dx, second.dy, current.dx, current.dy);
      case 'c':
        final first = current + Offset(read(), read());
        final second = current + Offset(read(), read());
        final end = current + Offset(read(), read());
        path.cubicTo(first.dx, first.dy, second.dx, second.dy, end.dx, end.dy);
        current = end;
      case 'A':
        final radius = Radius.elliptical(read().abs(), read().abs());
        final rotation = read() * math.pi / 180;
        final large = readFlag() != '0';
        final clockwise = readFlag() != '0';
        current = Offset(read(), read());
        path.arcToPoint(current, radius: radius, rotation: rotation, largeArc: large, clockwise: clockwise);
      case 'a':
        arc();
      case 'Z':
      case 'z':
        path.close();
        current = start;
      default:
        cursor = tokens.length;
    }
  }
  return path;
}

class _OtpFieldPainter extends CustomPainter {
  const _OtpFieldPainter();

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
    void wash(Offset center, double radius, Color color) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    wash(Offset(-size.width * 0.08, size.height * 0.02), size.width * 0.62, const Color(0xFFDDF5F3).withValues(alpha: 0.85));
    wash(Offset(size.width * 0.92, size.height * 0.08), size.width * 0.28, const Color(0xFFDDF5F3).withValues(alpha: 0.55));
    wash(Offset(size.width * 0.08, size.height * 0.96), size.width * 0.46, const Color(0xFFD7F3F0).withValues(alpha: 0.8));

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFD3EEEC);
    canvas.drawArc(Rect.fromCircle(center: Offset(size.width * 1.05, size.height * 0.08), radius: size.width * 0.42), 2.2, 1.5, false, line);
    canvas.drawArc(Rect.fromCircle(center: Offset(-size.width * 0.12, size.height * 0.98), radius: size.width * 0.46), 5.1, 1.2, false, line);

    void dot(Offset center, double radius) {
      canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF7ED3D4));
    }

    dot(Offset(size.width * 0.86, size.height * 0.16), 4);
    dot(Offset(size.width * 0.18, size.height * 0.9), 3.5);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
