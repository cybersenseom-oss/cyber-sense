import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/extensions/context_x.dart';

const _privacyContact = 'cybersenseom@gmail.com';

class PrivacyNoticeScreen extends StatelessWidget {
  const PrivacyNoticeScreen({super.key});

  Future<void> _email() async {
    final uri = Uri(scheme: 'mailto', path: _privacyContact);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    TextStyle body(Color color, {FontWeight weight = FontWeight.w500, double size = 16, double height = 1.45, TextDecoration? decoration}) {
      return TextStyle(fontFamily: family, color: color, fontWeight: weight, fontSize: size, height: height, decoration: decoration, decorationColor: color);
    }

    final paragraphs = [s.privacyNoticeCollect, s.privacyNoticeAnalysis, s.privacyNoticeRetention, s.privacyNoticePurpose];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.overlay,
      child: Scaffold(
        backgroundColor: context.page,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: IconButton(
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/privacy-message');
                    }
                  },
                  icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: context.ink),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
                  children: [
                    Text(s.privacyNoticeTitle, style: body(context.ink, weight: FontWeight.w800, size: 28, height: 1.15)),
                    const SizedBox(height: 20),
                    for (final paragraph in paragraphs) ...[
                      Text(paragraph, style: body(context.ink)),
                      const SizedBox(height: 16),
                    ],
                    Text.rich(
                      TextSpan(
                        style: body(context.ink),
                        children: [
                          TextSpan(text: s.privacyNoticeDetails),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.baseline,
                            baseline: TextBaseline.alphabetic,
                            child: GestureDetector(
                              onTap: () => context.push('/privacy'),
                              child: Text(s.privacyNoticePolicy, style: body(const Color(0xFF12A8A0), weight: FontWeight.w700, decoration: TextDecoration.underline)),
                            ),
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(s.privacyNoticeContact, style: body(context.ink, weight: FontWeight.w800, size: 18, height: 1.2)),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: _email,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF12A8A0),
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(_privacyContact, style: body(const Color(0xFF12A8A0), weight: FontWeight.w700, decoration: TextDecoration.underline)),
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
}
