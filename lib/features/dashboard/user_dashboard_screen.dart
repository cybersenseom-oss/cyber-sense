import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/theme/app_colors.dart';
import '../../core/extensions/context_x.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/widgets/brand.dart';
import '../../state/auth_controller.dart';

String _hello(S s, String? fullName) {
  final name = (fullName ?? '').trim();
  if (name.isEmpty || name.contains('@')) return s.homeHello;
  final first = name.split(RegExp(r'\s+')).first;
  return s.homeHelloName(first);
}

class HomeColors {
  static const teal = Color(0xFF12D6B6);
  static const tealDeep = Color(0xFF19C4B0);
  static const mint = Color(0xFFE7FBF6);
  static const blueBg = Color(0xFFEAF6FC);
  static const lavender = Color(0xFFF3ECFC);
  static const cream = Color(0xFFFFF6E6);
  static const ink = Color(0xFF080B14);
  static const navy = Color(0xFF172D56);
  static const purple = Color(0xFF9348E8);
  static const blue = Color(0xFF1599D8);
  static const amber = Color(0xFFF3A51B);
  static const red = Color(0xFFF04444);
}

class UserDashboardScreen extends StatelessWidget {
  const UserDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (context.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: context.isDark ? const Color(0xFF071214) : const Color(0xFFF7FBFE),
        drawer: const _HomeDrawer(),
      body: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _BackdropPainter(dark: context.isDark)),
              ),
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final pad = constraints.maxWidth * 0.055;
                      return CustomScrollView(
                        slivers: [
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(pad, 2, pad, 0),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _HomeHeader(),
                                  const SizedBox(height: 14),
                                  Text(
                                    _hello(s, context.watch<AuthController>().user?.fullName),
                                    style: TextStyle(
                                      color: context.ink,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 28,
                                      height: 1.05,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    context.watch<AuthController>().isGuest ? s.guestHello : s.homeStay,
                                    style: TextStyle(
                                      color: context.muted,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 14.5,
                                      height: 1.2,
                                    ),
                                  ),
                                  if (context.watch<AuthController>().isGuest) ...[
                                    const SizedBox(height: 10),
                                    Text(s.guestBody, style: TextStyle(color: context.muted, fontSize: 13, height: 1.35)),
                                    TextButton(onPressed: () => context.push('/signup'), child: Text(s.guestCreateAccount)),
                                  ],
                const SizedBox(height: 14),
                                  const _PromoBanner(),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      const ShieldEyeMark(size: 32),
                                      const SizedBox(width: 8),
                                      Text(
                                        s.homeServices,
                                        style: TextStyle(
                                          color: context.ink,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 20,
                                          height: 1.05,
                                        ),
                                      ),
                                    ],
                                  ),
              const SizedBox(height: 12),
                                  _ServiceGrid(
                                    onEmail: () =>
                                        context.push('/app/scan/gmail'),
                                    onLink: () =>
                                        context.push('/app/scan/link'),
                                    onTips: () => context.go('/app/tips'),
                                    onNews: () => context.go('/app/news'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(pad, 8, pad, 0),
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: SizedBox(
                                  height: 128,
                                  width: double.infinity,
                                  child: CustomPaint(painter: _WavePainter(dark: context.isDark)),
                                ),
                              ),
                            ),
                        ),
                    ],
                  );
                },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          IconButton(
            onPressed: () => Scaffold.of(context).openDrawer(),
            icon: Icon(
              Icons.menu_rounded,
              color: context.ink,
              size: 26,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
          const Expanded(
            child: Center(child: ShieldEyeMark(size: 48)),
          ),
          if (context.watch<AuthController>().isGuest)
            const SizedBox(width: 36, height: 36)
          else
          IconButton(
            onPressed: () => context.push('/app/home/activity'),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  color: context.ink,
                  size: 26,
                ),
                const Positioned(top: 1, right: 1, child: _AlertDot()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertDot extends StatelessWidget {
  const _AlertDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: HomeColors.red,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.2),
      ),
    );
  }
}

class _HomeDrawer extends StatelessWidget {
  const _HomeDrawer();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Drawer(
      backgroundColor: context.page,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            ListTile(
              leading: Icon(
                Icons.settings_outlined,
                color: context.ink,
              ),
              title: Text(s.homeMenuSettings),
              onTap: () {
                Navigator.pop(context);
                context.push('/app/account/settings');
              },
            ),
            if (!context.watch<AuthController>().isGuest)
              ListTile(
                leading: Icon(
                  Icons.history_rounded,
                  color: context.ink,
                ),
                title: Text(s.homeMenuActivity, style: TextStyle(color: context.ink)),
                onTap: () {
                  Navigator.pop(context);
                  context.push('/app/home/activity');
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      height: 154,
      padding: const EdgeInsets.fromLTRB(18, 16, 6, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: context.isDark
              ? [context.card, context.wash(HomeColors.mint, HomeColors.teal), const Color(0xFF123E3A)]
              : const [Color(0xFFF7FFFD), Color(0xFFE7FBF6), Color(0xFFC9F7F0)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF12D6B6).withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    s.homeBannerTitle,
                    style: TextStyle(
                      color: context.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      height: 1.15,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    s.homeBannerBody,
                    style: TextStyle(
                      color: context.muted,
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Expanded(
            flex: 2,
            child: Center(child: ShieldEyeMark(size: 96)),
          ),
        ],
      ),
    );
  }
}

class _ServiceGrid extends StatelessWidget {
  const _ServiceGrid({
    required this.onEmail,
    required this.onLink,
    required this.onTips,
    required this.onNews,
  });

  final VoidCallback onEmail;
  final VoidCallback onLink;
  final VoidCallback onTips;
  final VoidCallback onNews;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _ServiceCard(
                title: s.homeEmailTitle,
                body: s.homeEmailBody,
                icon: Icons.mail_outline_rounded,
                color: HomeColors.mint,
                accent: HomeColors.teal,
                onTap: onEmail,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ServiceCard(
                title: s.homeLinkTitle,
                body: s.homeLinkBody,
                icon: Icons.link_rounded,
                color: HomeColors.blueBg,
                accent: HomeColors.blue,
                onTap: onLink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ServiceCard(
                title: s.homeTipsTitle,
                body: s.homeTipsBody,
                icon: Icons.lightbulb_outline_rounded,
                color: HomeColors.lavender,
                accent: HomeColors.purple,
                onTap: onTips,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ServiceCard(
                title: s.homeNewsTitle,
                body: s.homeNewsBody,
                icon: Icons.newspaper_outlined,
                color: HomeColors.cream,
                accent: HomeColors.amber,
                onTap: onNews,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.title,
    required this.body,
    required this.icon,
    required this.color,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String body;
  final IconData icon;
  final Color color;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          height: 138,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: context.isDark
                  ? [context.card, context.wash(color, accent)]
                  : [color, Color.lerp(color, accent, 0.22)!],
            ),
          ),
        child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                Icon(icon, color: accent, size: 26),
              const Spacer(),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          body,
                          style: TextStyle(
                            color: context.muted,
                            fontWeight: FontWeight.w500,
                            fontSize: 12.5,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: context.isDark ? const Color(0xFF12343A) : Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: accent,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      Offset(size.width * 0.02, size.height * 0.02),
      size.width * 0.42,
      Paint()..color = AppColors.decorBlob(dark).withValues(alpha: dark ? 1 : 0.9),
    );
    canvas.drawCircle(
      Offset(size.width * 0.98, size.height * 0.08),
      size.width * 0.28,
      Paint()..color = AppColors.decorMist(dark).withValues(alpha: dark ? 1 : 0.85),
    );
    canvas.drawCircle(
      Offset(size.width * 0.86, size.height * 0.13),
      5,
      Paint()..color = AppColors.decorSpark(dark),
    );
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter oldDelegate) => oldDelegate.dark != dark;
}

class _WavePainter extends CustomPainter {
  const _WavePainter({required this.dark});

  final bool dark;

  Path _band(Size size, double y, double amp, double depth) {
    return Path()
      ..moveTo(0, y)
      ..quadraticBezierTo(
        size.width * 0.28,
        y - amp,
        size.width * 0.55,
        y + amp * 0.15,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        y + amp,
        size.width,
        y + amp * 0.25,
      )
      ..lineTo(size.width, y + depth)
      ..quadraticBezierTo(
        size.width * 0.7,
        y + depth + amp * 0.3,
        size.width * 0.35,
        y + depth,
      )
      ..quadraticBezierTo(
        size.width * 0.12,
        y + depth - amp * 0.2,
        0,
        y + depth,
      )
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _band(size, size.height * 0.28, 16, 14),
      Paint()..color = AppColors.decorBand(dark),
    );
    canvas.drawPath(
      _band(size, size.height * 0.46, 20, 16),
      Paint()..color = AppColors.decorMist(dark),
    );
    canvas.drawPath(
      _band(size, size.height * 0.64, 14, 12),
      Paint()..color = AppColors.decorBandSoft(dark),
    );
    final line = Path()
      ..moveTo(0, size.height * 0.36)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.18,
        size.width * 0.55,
        size.height * 0.40,
      )
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.58,
        size.width,
        size.height * 0.34,
      );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = AppColors.decorLine(dark),
    );
    canvas.drawCircle(
      Offset(size.width * 0.80, size.height * 0.52),
      4.5,
      Paint()..color = AppColors.decorDot,
    );
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) => oldDelegate.dark != dark;
}
