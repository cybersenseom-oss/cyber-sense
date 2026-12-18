import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/theme/app_colors.dart';
import '../../features/dashboard/user_dashboard_screen.dart';
import '../../state/auth_controller.dart';
import 'brand.dart';

/// Opens the activity list without switching the current bottom tab.
String activityRoute(BuildContext context) {
  final path = GoRouterState.of(context).uri.path;
  if (path.startsWith('/admin')) return '/admin/home/activity';
  if (path.startsWith('/app/scan')) return '/app/scan/activity';
  if (path.startsWith('/app/reports')) return '/app/reports/activity';
  if (path.startsWith('/app/tips')) return '/app/tips/activity';
  if (path.startsWith('/app/news')) return '/app/news/activity';
  if (path.startsWith('/app/account')) return '/app/account/activity';
  return '/app/home/activity';
}

void openActivity(BuildContext context) => context.push(activityRoute(context));

void openBack(BuildContext context) {
  if (context.canPop()) {
    context.pop();
    return;
  }
  final path = GoRouterState.of(context).uri.path;
  if (path.startsWith('/admin')) {
    context.go('/admin/home');
  } else if (path.startsWith('/app/scan')) {
    context.go('/app/scan');
  } else if (path.startsWith('/app/reports')) {
    context.go('/app/reports');
  } else if (path.startsWith('/app/tips')) {
    context.go('/app/tips');
  } else if (path.startsWith('/app/news')) {
    context.go('/app/news');
  } else if (path.startsWith('/app/account')) {
    context.go('/app/account');
  } else {
    context.go('/app/home');
  }
}

class AppPageHeader extends StatelessWidget {
  const AppPageHeader({super.key, this.showBell = true, this.foregroundColor});

  final bool showBell;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final back = Directionality.of(context) == TextDirection.rtl ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded;
    final iconColor = foregroundColor ?? (Theme.of(context).brightness == Brightness.dark ? Colors.white : HomeColors.ink);
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconButton(
              onPressed: () => openBack(context),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: Icon(back, size: 18, color: iconColor),
            ),
          ),
          const ShieldEyeMark(size: 48),
          if (showBell && !context.watch<AuthController>().isGuest)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                onPressed: () => openActivity(context),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: Icon(Icons.notifications_none_rounded, size: 24, color: iconColor),
              ),
            ),
        ],
      ),
    );
  }
}

class AppPageShell extends StatelessWidget {
  const AppPageShell({super.key, required this.child, this.backgroundColor, this.showDecor = true});

  final Widget child;
  final Color? backgroundColor;
  final bool showDecor;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final background = backgroundColor ?? (dark ? AppColors.darkScaffold : Colors.white);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: background,
        body: Stack(
          children: [
            if (showDecor) Positioned.fill(child: CustomPaint(painter: AppWavePainter(dark: dark))),
            Positioned.fill(child: SafeArea(bottom: false, child: child)),
          ],
        ),
      ),
    );
  }
}

class AppWavePainter extends CustomPainter {
  const AppWavePainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(Offset(-size.width * 0.08, size.height * 0.03), size.width * 0.36, Paint()..color = AppColors.decorBlob(dark));
    canvas.drawCircle(Offset(size.width * 0.92, size.height * 0.12), 4, Paint()..color = AppColors.decorSpark(dark));
    final line = Path()
      ..moveTo(0, size.height * 0.9)
      ..quadraticBezierTo(size.width * 0.32, size.height * 0.82, size.width * 0.62, size.height * 0.92)
      ..quadraticBezierTo(size.width * 0.84, size.height * 0.98, size.width, size.height * 0.88);
    canvas.drawPath(line, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.4..color = AppColors.decorLine(dark));
    canvas.drawCircle(Offset(size.width * 0.76, size.height * 0.94), 4, Paint()..color = AppColors.decorDot);
  }

  @override
  bool shouldRepaint(covariant AppWavePainter oldDelegate) => oldDelegate.dark != dark;
}
