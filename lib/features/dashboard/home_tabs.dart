import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_x.dart';
import '../../core/widgets/app_chrome.dart';
import 'user_dashboard_screen.dart';

class ScanHubScreen extends StatelessWidget {
  const ScanHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AppPageShell(
      child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
          children: [
            const AppPageHeader(),
            const SizedBox(height: 6),
            Text(s.navScan, style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 30, height: 1.05)),
            const SizedBox(height: 8),
            Text(s.homeStay, style: TextStyle(color: context.muted, fontSize: 14.5, height: 1.35)),
            const SizedBox(height: 18),
            _ScanSquare(
              icon: Icons.mail_outline_rounded,
              background: context.wash(HomeColors.mint, HomeColors.teal),
              color: HomeColors.teal,
              title: s.homeEmailTitle,
              body: s.homeEmailBody,
              onTap: () => context.push('/app/scan/gmail'),
            ),
            const SizedBox(height: 16),
            _ScanSquare(
              icon: Icons.link_rounded,
              background: context.wash(HomeColors.blueBg, HomeColors.blue),
              color: HomeColors.blue,
              title: s.homeLinkTitle,
              body: s.homeLinkBody,
              onTap: () => context.push('/app/scan/link'),
            ),
            const SizedBox(height: 16),
            Text(s.scanDisclaimer, style: TextStyle(color: context.muted, fontSize: 13, height: 1.35)),
          ],
        ),
    );
  }
}

class _ScanSquare extends StatelessWidget {
  const _ScanSquare({
    required this.icon,
    required this.background,
    required this.color,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final IconData icon;
  final Color background;
  final Color color;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.28,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [background, Color.lerp(background, color, 0.28)!],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(22)),
                    child: Icon(icon, color: color, size: 38),
                  ),
                  const Spacer(),
                  Text(title, style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 26, height: 1.1)),
                  const SizedBox(height: 8),
                  Text(body, style: TextStyle(color: context.muted, fontWeight: FontWeight.w500, fontSize: 15, height: 1.35)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

