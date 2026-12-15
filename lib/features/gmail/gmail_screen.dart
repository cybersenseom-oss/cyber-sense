import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/extensions/context_x.dart';
import '../../core/widgets/app_chrome.dart';
import '../../core/widgets/cs_layout.dart';
import '../../state/gmail_controller.dart';
import '../dashboard/user_dashboard_screen.dart';

class GmailScreen extends StatefulWidget {
  const GmailScreen({super.key});

  @override
  State<GmailScreen> createState() => _GmailScreenState();
}

class _GmailScreenState extends State<GmailScreen> with WidgetsBindingObserver {
  String? _openId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<GmailController>().refresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) context.read<GmailController>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final gmail = context.watch<GmailController>();
    final connected = gmail.status['connected'] == true;
    final summary = Map<String, dynamic>.from(gmail.scans['summary'] as Map? ?? {});
    final results = (gmail.scans['results'] as List? ?? []).whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: context.isDark ? const Color(0xFF071214) : const Color(0xFFF7FBFE),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
            children: [
              const AppPageHeader(),
              Text(s.gmailTitle, style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 28)),
              const SizedBox(height: 8),
              Text(s.gmailIntro, style: const TextStyle(color: HomeColors.navy, fontSize: 14.5, height: 1.35)),
              const SizedBox(height: 16),
              if (gmail.loading) const LinearProgressIndicator(color: HomeColors.teal, backgroundColor: Color(0xFFE7FBF6)),
              if (gmail.error == 'offline') Text(s.gmailOffline, style: const TextStyle(color: HomeColors.navy)),
              if (gmail.error == 'failed') Text(s.gmailError, style: const TextStyle(color: Color(0xFF991B1B))),
              const SizedBox(height: 8),
              _StatusCard(connected: connected, email: '${gmail.status['email'] ?? ''}', synced: '${gmail.status['last_sync_at'] ?? ''}', expired: gmail.status['token_expired'] == true),
              const SizedBox(height: 14),
              if (!connected)
                FilledButton(
                  onPressed: gmail.loading ? null : () => gmail.connect(),
                  style: FilledButton.styleFrom(backgroundColor: HomeColors.teal, minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: Text(s.gmailConnect),
                )
              else ...[
                FilledButton(
                  onPressed: gmail.loading ? null : gmail.scan,
                  style: FilledButton.styleFrom(backgroundColor: HomeColors.navy, minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: Text(s.gmailScan),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: gmail.loading
                      ? null
                      : () async {
                          final ok = await confirmAction(context, title: s.gmailDisconnect, message: s.gmailDisconnectConfirm, confirmLabel: s.gmailDisconnect);
                          if (ok) await gmail.disconnect();
                        },
                  style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF991B1B), minimumSize: const Size.fromHeight(48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: Text(s.gmailDisconnect),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  _Count(label: s.gmailTotal, value: '${summary['total'] ?? 0}'),
                  _Count(label: s.gmailSafe, value: '${summary['SAFE'] ?? 0}'),
                  _Count(label: s.gmailSuspicious, value: '${summary['SUSPICIOUS'] ?? 0}'),
                  _Count(label: s.gmailMalicious, value: '${summary['MALICIOUS'] ?? 0}'),
                ],
              ),
              const SizedBox(height: 16),
              if (results.isEmpty) Text(s.gmailEmpty, style: const TextStyle(color: HomeColors.navy)) else
                for (final item in results) _ResultCard(
                  item: item,
                  open: _openId == '${item['id']}',
                  onToggle: () => setState(() => _openId = _openId == '${item['id']}' ? null : '${item['id']}'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.connected, required this.email, required this.synced, required this.expired});

  final bool connected;
  final String email;
  final String synced;
  final bool expired;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(connected ? s.gmailConnected : s.gmailDisconnected, style: TextStyle(color: connected ? const Color(0xFF065F46) : HomeColors.navy, fontWeight: FontWeight.w800, fontSize: 16)),
          if (email.isNotEmpty) ...[const SizedBox(height: 6), Text(email, style: TextStyle(color: context.ink, fontWeight: FontWeight.w600))],
          const SizedBox(height: 6),
          Text(connected ? s.gmailReadonly : s.gmailPermissionOff, style: const TextStyle(color: HomeColors.navy, fontSize: 13)),
          if (expired) Text(s.gmailExpired, style: const TextStyle(color: Color(0xFF92400E), fontSize: 13)),
          if (synced.isNotEmpty) Text('${s.gmailSynced} $synced', style: const TextStyle(color: HomeColors.navy, fontSize: 12)),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Text(value, style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 18)),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: HomeColors.navy, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.item, required this.open, required this.onToggle});

  final Map<String, dynamic> item;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final verdict = '${item['verdict'] ?? ''}';
    final color = switch (verdict) {
      'MALICIOUS' => const Color(0xFF991B1B),
      'SUSPICIOUS' => const Color(0xFF92400E),
      'SAFE' => const Color(0xFF065F46),
      _ => const Color(0xFF747B8D),
    };
    final reasons = (item['reasons'] as List? ?? []).map((reason) => '$reason').toList();
    final urls = (item['suspicious_urls'] as List? ?? []).map((url) => '$url').toList();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${item['subject'] ?? ''}', style: TextStyle(color: context.ink, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('${item['sender'] ?? ''}', style: const TextStyle(color: HomeColors.navy, fontSize: 13)),
          const SizedBox(height: 6),
          Text('${_label(s, verdict)} · ${item['risk_score'] ?? '—'} / 100', style: TextStyle(color: color, fontWeight: FontWeight.w800)),
          TextButton(onPressed: onToggle, child: Text(open ? s.gmailHide : s.gmailView)),
          if (open) ...[
            Text('${item['recommendation'] ?? ''}', style: const TextStyle(color: HomeColors.navy, height: 1.35)),
            if (reasons.isNotEmpty) Text(reasons.join(', '), style: TextStyle(color: context.ink, fontSize: 13)),
            for (final url in urls) Text(url, style: const TextStyle(color: Color(0xFF1599D8), fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

String _label(dynamic s, String verdict) {
  return switch (verdict) {
    'MALICIOUS' => s.gmailMalicious,
    'SUSPICIOUS' => s.gmailSuspicious,
    'SAFE' => s.gmailSafe,
    _ => s.gmailUnknown,
  };
}
