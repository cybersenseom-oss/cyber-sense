import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/theme/app_colors.dart';
import '../../core/extensions/context_x.dart';
import '../../core/widgets/app_chrome.dart';
import '../../core/widgets/brand.dart';
import '../../state/tips_controller.dart';
import 'tips_catalog.dart';

class TipsScreen extends StatefulWidget {
  const TipsScreen({super.key});

  @override
  State<TipsScreen> createState() => _TipsScreenState();
}

class _TipsScreenState extends State<TipsScreen> {
  String? _language;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';
    if (_language == code) return;
    _language = code;
    final tips = context.read<TipsController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) tips.load(code);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = _TipType(context);
    final controller = context.watch<TipsController>();
    final live = tipsFromApi(controller.items);
    final tips = live.isNotEmpty ? live : sampleTips(s);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (context.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: context.page,
        body: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _TipsWavePainter(dark: context.isDark))),
            SafeArea(
              bottom: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
                children: [
                  _TipsHeader(
                    onBack: () => context.canPop() ? context.pop() : context.go('/app/home'),
                    onBell: () => openActivity(context),
                  ),
                  const SizedBox(height: 8),
                  Text(s.tipsScreenTitle, style: type.title),
                  const SizedBox(height: 10),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: context.wash(const Color(0xFFE5FAF5), _TipColors.teal), borderRadius: BorderRadius.circular(20)),
                      child: Text(s.tipsBadge, style: type.badge),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (controller.loading)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator(color: _TipColors.teal)),
                    ),
                  if (controller.error == 'failed') Text(s.tipsError, style: type.summary),
                  for (final tip in tips) ...[
                    TipCard(tip: tip, onTap: () => context.push('/app/tips/tip/${tip.id}')),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TipDetailsScreen extends StatelessWidget {
  const TipDetailsScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = _TipType(context);
    final controller = context.watch<TipsController>();
    final live = tipsFromApi(controller.items);
    final tip = findTip(s, id, live: live.isNotEmpty ? live : sampleTips(s));
    final back = Directionality.of(context) == TextDirection.rtl ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (context.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: context.page,
        body: SafeArea(
          child: tip == null
              ? Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(onPressed: () => context.pop(), icon: Icon(back, size: 18, color: context.ink)),
                      Text(s.tipsMissing, style: type.summary),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: IconButton(
                        onPressed: () => context.pop(),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                        icon: Icon(back, size: 18, color: context.ink),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: tip.background, borderRadius: BorderRadius.circular(18)),
                      child: Icon(tip.icon, color: tip.iconColor, size: 32),
                    ),
                    const SizedBox(height: 14),
                    Text(tip.title, style: type.section),
                    const SizedBox(height: 8),
                    Text(tip.summary, style: type.summary),
                    const SizedBox(height: 14),
                    Text(tip.detail, style: type.body),
                    const SizedBox(height: 16),
                    Text(s.tipsActions, style: type.section.copyWith(fontSize: 16)),
                    const SizedBox(height: 8),
                    for (final action in tip.actions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(Icons.check_rounded, size: 16, color: _TipColors.teal),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(action, style: type.body)),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _TipsHeader extends StatelessWidget {
  const _TipsHeader({required this.onBack, required this.onBell});

  final VoidCallback onBack;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) {
    final back = Directionality.of(context) == TextDirection.rtl ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded;
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconButton(
              onPressed: onBack,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: Icon(back, size: 18, color: context.ink),
            ),
          ),
          const ShieldEyeMark(size: 48),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IconButton(
              onPressed: onBell,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: Icon(Icons.notifications_none_rounded, size: 24, color: context.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class TipCard extends StatelessWidget {
  const TipCard({super.key, required this.tip, required this.onTap});

  final TipItem tip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = _TipType(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: context.card,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: const Color(0xFFB7D7EA).withValues(alpha: 0.5), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: context.wash(tip.background, tip.iconColor), borderRadius: BorderRadius.circular(16)),
                  child: Icon(tip.icon, color: tip.iconColor, size: 30),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tip.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: type.cardTitle),
                      const SizedBox(height: 4),
                      Text(tip.summary, maxLines: 2, overflow: TextOverflow.ellipsis, style: type.summary),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TipsWavePainter extends CustomPainter {
  const _TipsWavePainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(Offset(-size.width * 0.1, size.height * 0.02), size.width * 0.42, Paint()..color = AppColors.decorBlob(dark));
    canvas.drawCircle(Offset(size.width * 0.96, size.height * 0.16), size.width * 0.22, Paint()..color = AppColors.decorMist(dark));
    final upper = Path()
      ..moveTo(size.width * 0.42, size.height * 0.18)
      ..quadraticBezierTo(size.width * 0.7, size.height * 0.1, size.width, size.height * 0.2);
    canvas.drawPath(upper, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.3..color = AppColors.decorLineSoft(dark));

    Path band(double y, double amp) {
      return Path()
        ..moveTo(0, y)
        ..quadraticBezierTo(size.width * 0.28, y - amp, size.width * 0.55, y + amp * 0.2)
        ..quadraticBezierTo(size.width * 0.82, y + amp, size.width, y + amp * 0.15)
        ..lineTo(size.width, y + 20)
        ..quadraticBezierTo(size.width * 0.6, y + 30, size.width * 0.2, y + 14)
        ..lineTo(0, y + 16)
        ..close();
    }

    canvas.drawPath(band(size.height * 0.8, 16), Paint()..color = AppColors.decorBand(dark));
    canvas.drawPath(band(size.height * 0.88, 12), Paint()..color = AppColors.decorBandSoft(dark));
    final line = Path()
      ..moveTo(0, size.height * 0.86)
      ..quadraticBezierTo(size.width * 0.32, size.height * 0.78, size.width * 0.62, size.height * 0.88)
      ..quadraticBezierTo(size.width * 0.84, size.height * 0.94, size.width, size.height * 0.84);
    canvas.drawPath(line, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.4..color = AppColors.decorLine(dark));
    canvas.drawCircle(Offset(size.width * 0.78, size.height * 0.9), 4, Paint()..color = AppColors.decorDot);
  }

  @override
  bool shouldRepaint(covariant _TipsWavePainter oldDelegate) => oldDelegate.dark != dark;
}

class _TipColors {
  static const navy = Color(0xFF182044);
  static const teal = Color(0xFF16CFB6);
}

class _TipType {
  _TipType(BuildContext context)
      : family = Theme.of(context).textTheme.bodyLarge?.fontFamily,
        ink = context.ink,
        navy = context.isDark ? const Color(0xFFE5E7EB) : _TipColors.navy,
        muted = context.muted;

  final String? family;
  final Color ink;
  final Color navy;
  final Color muted;

  TextStyle _style(double size, FontWeight weight, Color color, {double height = 1.3}) {
    return TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, color: color, height: height);
  }

  TextStyle get title => _style(32, FontWeight.w800, ink, height: 1);
  TextStyle get badge => _style(12.5, FontWeight.w600, navy, height: 1);
  TextStyle get cardTitle => _style(14.5, FontWeight.w800, ink, height: 1.2);
  TextStyle get summary => _style(12.5, FontWeight.w400, muted, height: 1.35);
  TextStyle get section => _style(22, FontWeight.w800, ink, height: 1.2);
  TextStyle get body => _style(14.5, FontWeight.w400, navy, height: 1.45);
}
