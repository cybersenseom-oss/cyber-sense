import 'package:email_validator/email_validator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/theme/app_colors.dart';
import '../../core/extensions/context_x.dart';
import '../../core/utils/messages.dart';
import '../../core/widgets/app_chrome.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/cs_layout.dart';
import '../../state/scan_controller.dart';
import 'reports_dashboard.dart';

class LinkScanScreen extends StatefulWidget {
  const LinkScanScreen({super.key});

  @override
  State<LinkScanScreen> createState() => _LinkScanScreenState();
}

class _LinkScanScreenState extends State<LinkScanScreen> {
  final _input = TextEditingController();
  ScanRecord? _result;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final text = _input.text.trim();
    if (text.isEmpty) {
      setState(() {
        _error = context.s.validationRequired;
        _result = null;
      });
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
      _result = null;
    });
    try {
      final record = await context.read<ScanController>().checkLink(text);
      if (!mounted) return;
      setState(() {
        _result = record;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = messageFor(context.s, error);
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    return AppPageShell(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
        children: [
          const AppPageHeader(showBell: false),
          const SizedBox(height: 8),
          Text(s.urlChecker, style: TextStyle(fontFamily: family, color: context.ink, fontWeight: FontWeight.w800, fontSize: 28, height: 1.1)),
          const SizedBox(height: 8),
          Text(s.scanLinkHint, style: TextStyle(fontFamily: family, color: context.muted, fontSize: 14.5, height: 1.35)),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.card,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: const Color(0xFF8ED8E8).withValues(alpha: 0.28), blurRadius: 24, offset: const Offset(0, 8))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _input,
                  keyboardType: TextInputType.url,
                  minLines: 3,
                  maxLines: 5,
                  style: context.fieldStyle(size: 15),
                  decoration: InputDecoration(
                    hintText: s.scanLinkField,
                    hintStyle: TextStyle(fontFamily: family, color: context.muted, fontSize: 15),
                    prefixIcon: Icon(Icons.link_rounded, color: context.muted),
                    filled: true,
                    fillColor: context.fieldFill,
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD5DEE8))),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF16D3B9), width: 1.3)),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(fontFamily: family, color: const Color(0xFFD14343), fontSize: 13, fontWeight: FontWeight.w500)),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  height: 52,
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: LinearGradient(colors: _busy ? const [Color(0xFF9FE7DC), Color(0xFF7DCFC4)] : const [Color(0xFF56D9C7), Color(0xFF19C6B1), Color(0xFF079F91)]),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _busy ? null : _run,
                        borderRadius: BorderRadius.circular(28),
                        child: Center(
                          child: _busy
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                              : Text(s.scanAction, style: TextStyle(fontFamily: family, color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_result != null) ...[
            const SizedBox(height: 14),
            _ResultCard(record: _result!),
          ],
          const SizedBox(height: 12),
          Text(s.scanLinkDisclaimer, style: TextStyle(fontFamily: family, color: context.muted, fontSize: 12.5, height: 1.35)),
        ],
      ),
    );
  }
}

class EmailScanScreen extends StatefulWidget {
  const EmailScanScreen({super.key});

  @override
  State<EmailScanScreen> createState() => _EmailScanScreenState();
}

class _EmailScanScreenState extends State<EmailScanScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  ScanRecord? _result;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _input.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final s = context.s;
    final text = _input.text.trim();
    if (text.isEmpty) {
      setState(() {
        _error = s.scanEmailRequired;
        _result = null;
      });
      return;
    }
    if (!EmailValidator.validate(text)) {
      setState(() {
        _error = s.scanEmailInvalid;
        _result = null;
      });
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
      _result = null;
    });
    try {
      final record = await context.read<ScanController>().checkEmail(text);
      if (!mounted) return;
      setState(() {
        _result = record;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = messageFor(context.s, error);
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    TextStyle type(double size, FontWeight weight, Color color, {double height = 1.3}) {
      return TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, color: color, height: height);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.overlay,
      child: Scaffold(
        backgroundColor: context.page,
        body: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _EmailWavePainter(dark: context.isDark))),
            SafeArea(
              bottom: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
                children: [
                  SizedBox(
                    height: 48,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: IconButton(
                            onPressed: () => context.canPop() ? context.pop() : context.go('/app/scan'),
                            icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: context.ink),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                          ),
                        ),
                        const ShieldEyeMark(size: 48),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Center(child: _EnvelopeBadge()),
                  const SizedBox(height: 14),
                  Text(s.scanEmailTitle, textAlign: TextAlign.center, style: type(28, FontWeight.w800, context.ink, height: 1.1)),
                  const SizedBox(height: 8),
                  Text(s.scanEmailIntro, textAlign: TextAlign.center, style: type(14.5, FontWeight.w400, context.muted, height: 1.4)),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    decoration: BoxDecoration(
                      color: context.card,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: const Color(0xFF8ED8E8).withValues(alpha: 0.28), blurRadius: 24, offset: const Offset(0, 8))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.scanEmailLabel, style: type(16, FontWeight.w800, context.ink)),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _input,
                          focusNode: _focus,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          autocorrect: false,
                          enableSuggestions: false,
                          onSubmitted: (_) => _busy ? null : _run(),
                          style: context.fieldStyle(size: 15),
                          decoration: InputDecoration(
                            hintText: s.scanEmailField,
                            hintStyle: type(15, FontWeight.w400, const Color(0xFF8B97A8)),
                            prefixIcon: const Icon(Icons.mail_outline_rounded, color: Color(0xFF526987), size: 20),
                            filled: true,
                            fillColor: context.fieldFill,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD5DEE8))),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _EmailColors.teal, width: 1.3)),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(_error!, style: type(13, FontWeight.w500, const Color(0xFFD14343))),
                        ],
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 52,
                          width: double.infinity,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              gradient: LinearGradient(colors: _busy ? const [Color(0xFF9FE7DC), Color(0xFF7DCFC4)] : const [Color(0xFF56D9C7), Color(0xFF19C6B1), Color(0xFF079F91)]),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _busy ? null : _run,
                                borderRadius: BorderRadius.circular(28),
                                child: Center(
                                  child: _busy
                                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.search_rounded, color: Colors.white, size: 22),
                                            const SizedBox(width: 8),
                                            Text(s.scanEmailAction, style: type(16, FontWeight.w700, Colors.white, height: 1)),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: const Color(0xFFEAF5FC), borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, color: Color(0xFF79B6C8), size: 22),
                        const SizedBox(width: 10),
                        Expanded(child: Text(s.scanEmailInfo, style: type(13.5, FontWeight.w400, context.muted, height: 1.35))),
                      ],
                    ),
                  ),
                  if (_result != null) ...[
                    const SizedBox(height: 14),
                    _ResultCard(record: _result!),
                    const SizedBox(height: 8),
                    Text(s.scanDisclaimer, style: type(12.5, FontWeight.w400, context.muted, height: 1.35)),
                  ],
                  const SizedBox(height: 72),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmailColors {
  static const teal = Color(0xFF16D3B9);
}

class _EnvelopeBadge extends StatelessWidget {
  const _EnvelopeBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 84,
      height: 74,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: context.isDark ? const [Color(0xFF12343A), Color(0xFF0E2A2E)] : const [Color(0xFFF4FFFD), Color(0xFFE5FAF6)],
        ),
        boxShadow: [BoxShadow(color: const Color(0xFF16D3B9).withValues(alpha: 0.16), blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: const Icon(Icons.mail_outline_rounded, color: Color(0xFF13CDB8), size: 40),
    );
  }
}

class _EmailWavePainter extends CustomPainter {
  const _EmailWavePainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(Offset(size.width * 0.08, size.height * 0.08), size.width * 0.34, Paint()..color = AppColors.decorBlob(dark));
    canvas.drawCircle(Offset(size.width * 0.96, size.height * 0.12), size.width * 0.18, Paint()..color = AppColors.decorMist(dark));
    canvas.drawCircle(Offset(size.width * 0.88, size.height * 0.16), 4, Paint()..color = AppColors.decorSpark(dark));

    Path band(double y, double amp) {
      return Path()
        ..moveTo(0, y)
        ..quadraticBezierTo(size.width * 0.25, y - amp, size.width * 0.5, y + amp * 0.15)
        ..quadraticBezierTo(size.width * 0.78, y + amp, size.width, y + amp * 0.2)
        ..lineTo(size.width, y + 18)
        ..quadraticBezierTo(size.width * 0.7, y + 28, size.width * 0.3, y + 16)
        ..lineTo(0, y + 16)
        ..close();
    }

    canvas.drawPath(band(size.height * 0.34, 16), Paint()..color = AppColors.decorBand(dark));
    canvas.drawPath(band(size.height * 0.72, 18), Paint()..color = AppColors.decorBand(dark));
    canvas.drawPath(band(size.height * 0.80, 14), Paint()..color = AppColors.decorBandSoft(dark));
    final line = Path()
      ..moveTo(0, size.height * 0.76)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.68, size.width * 0.62, size.height * 0.78)
      ..quadraticBezierTo(size.width * 0.82, size.height * 0.86, size.width, size.height * 0.74);
    canvas.drawPath(line, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.4..color = AppColors.decorLine(dark));
    canvas.drawCircle(Offset(size.width * 0.78, size.height * 0.80), 4, Paint()..color = AppColors.decorDot);
  }

  @override
  bool shouldRepaint(covariant _EmailWavePainter oldDelegate) => oldDelegate.dark != dark;
}

class ThreatOverviewScreen extends StatefulWidget {
  const ThreatOverviewScreen({super.key});

  @override
  State<ThreatOverviewScreen> createState() => _ThreatOverviewScreenState();
}

class _ThreatOverviewScreenState extends State<ThreatOverviewScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(context.read<ScanController>().load);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final scans = context.watch<ScanController>();
    final latest = scans.records.take(5).toList();
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    return AppPageShell(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
        children: [
          const AppPageHeader(showBell: false),
          const SizedBox(height: 8),
          Text(s.threatAnalysis, style: TextStyle(fontFamily: family, color: context.ink, fontWeight: FontWeight.w800, fontSize: 28, height: 1.1)),
          const SizedBox(height: 8),
          Text(s.scanThreatHint, style: TextStyle(fontFamily: family, color: context.muted, fontSize: 14.5, height: 1.35)),
          const SizedBox(height: 18),
          Row(
            children: [
              _Count(label: s.scanCheckedLinks, value: scans.linkCount),
              const SizedBox(width: 10),
              _Count(label: s.scanCheckedEmails, value: scans.emailCount),
              const SizedBox(width: 10),
              _Count(label: s.scanHighRisk, value: scans.highCount),
            ],
          ),
          const SizedBox(height: 16),
          if (latest.isEmpty) EmptyPane(message: s.scanNoReports) else ...latest.map((item) => _ReportTile(record: item)),
          const SizedBox(height: 12),
          Text(s.scanDisclaimer, style: TextStyle(fontFamily: family, color: context.muted, fontSize: 12.5, height: 1.35)),
        ],
      ),
    );
  }
}

class ScanReportsScreen extends StatelessWidget {
  const ScanReportsScreen({super.key});

  @override
  Widget build(BuildContext context) => const ReportsDashboard();
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$value', style: context.text.headlineSmall),
              Text(label, style: context.text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.record});

  final ScanRecord record;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(record.kind == 'email' ? s.emailScanner : s.urlChecker, style: context.text.labelMedium)),
                _LevelChip(level: record.level),
              ],
            ),
            const SizedBox(height: 6),
            Text(record.preview, maxLines: 2, overflow: TextOverflow.ellipsis),
            Text(formatWhen(context, record.createdAt), style: context.text.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.record});

  final ScanRecord record;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScanResultSummary(record: record),
          ],
        ),
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.level});

  final String level;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final (label, tone) = switch (level) {
      'high' => (s.scanLevelHigh, 'failed'),
      'caution' => (s.scanLevelCaution, 'inactive'),
      _ => (s.scanLevelLow, 'success'),
    };
    return StatusChip(label: label, tone: tone);
  }
}
