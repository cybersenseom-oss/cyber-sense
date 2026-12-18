import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/theme/app_colors.dart';
import '../../core/extensions/context_x.dart';
import '../../core/scan/transparent_results.dart';
import '../../core/widgets/app_chrome.dart';
import '../../core/widgets/brand.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../state/scan_controller.dart';

enum _Range { week, month, all }

class ReportsDashboard extends StatefulWidget {
  const ReportsDashboard({super.key});

  @override
  State<ReportsDashboard> createState() => _ReportsDashboardState();
}

class _ReportsDashboardState extends State<ReportsDashboard> {
  int _tab = 0;
  _Range _range = _Range.week;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (mounted) context.read<ScanController>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = _ReportType(context);
    final records = _visible(context.watch<ScanController>().records);
    final threats = records.where(_countsAsThreat).length;
    final safe = records.where((item) => item.level == 'low').length;
    final emails = records.where((item) => item.kind == 'email').length;
    final buckets = _buckets(records);
    final recent = records.take(4).toList();
    final base = _reportsBase(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.overlay,
      child: Scaffold(
        backgroundColor: context.page,
        body: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _ReportWavePainter(dark: context.isDark))),
            SafeArea(
              bottom: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  _ReportHeader(
                    onBack: () => context.canPop() ? context.pop() : context.go('/app/home'),
                    onBell: () => openActivity(context),
                  ),
                  const SizedBox(height: 6),
                  Text(s.reportsTitle, style: type.title),
                  const SizedBox(height: 12),
                  _TabRow(
                    labels: [s.reportsOverview, s.reportsLinksTab, s.reportsEmailsTab, s.reportsTrend],
                    index: _tab,
                    onChanged: (value) => setState(() => _tab = value),
                  ),
                  const SizedBox(height: 14),
                  _SummaryCard(
                    rangeLabel: _rangeLabel(s),
                    onRange: _pickRange,
                    total: records.length,
                    safe: safe,
                    threats: threats,
                    emails: emails,
                    onTotal: () => _openList(),
                    onSafe: () => _openList(level: 'low'),
                    onThreats: () => _openList(level: 'threat'),
                    onEmails: () => _openList(kind: 'email'),
                  ),
                  const SizedBox(height: 12),
                  if (_tab == 3)
                    _TrendCard(
                      records: records,
                      rangeLabel: _rangeLabel(s),
                      onRange: _pickRange,
                      onDay: (day) => _openList(day: day, level: 'threat'),
                    )
                  else
                    _ThreatCard(
                      buckets: buckets,
                      total: buckets.total,
                      rangeLabel: _rangeLabel(s),
                      onRange: _pickRange,
                      onBucket: (bucket) => _openList(bucket: bucket),
                    ),
                  const SizedBox(height: 12),
                  _RecentCard(
                    records: recent,
                    empty: records.isEmpty,
                    onViewAll: () => context.push('$base/all?range=${_range.name}&kind=${_kindName()}'),
                    onOpen: (record) => context.push('$base/item/${record.id}'),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<ScanRecord> _visible(List<ScanRecord> records) {
    final now = DateTime.now();
    final cutoff = switch (_range) {
      _Range.week => now.subtract(const Duration(days: 7)),
      _Range.month => now.subtract(const Duration(days: 30)),
      _Range.all => null,
    };
    return records.where((item) {
      if (cutoff != null && item.createdAt.isBefore(cutoff)) return false;
      if (_tab == 1 && item.kind != 'link') return false;
      if (_tab == 2 && item.kind != 'email') return false;
      return true;
    }).toList();
  }

  String _kindName() => switch (_tab) {
        1 => 'link',
        2 => 'email',
        _ => 'all',
      };

  void _openList({String? kind, String? level, String? bucket, DateTime? day}) {
    final params = <String, String>{
      'range': _range.name,
      'kind': kind ?? _kindName(),
      if (level != null) 'level': level,
      if (bucket != null) 'bucket': bucket,
      if (day != null) 'day': '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
    };
    final query = params.entries.map((item) => '${item.key}=${Uri.encodeQueryComponent(item.value)}').join('&');
    context.push('${_reportsBase(context)}/all?$query');
  }

  String _rangeLabel(S s) => switch (_range) {
        _Range.week => s.reportsLast7,
        _Range.month => s.reportsLast30,
        _Range.all => s.reportsAllTime,
      };

  Future<void> _pickRange() async {
    final s = context.s;
    final picked = await showModalBottomSheet<_Range>(
      context: context,
      backgroundColor: context.page,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final range in _Range.values)
              ListTile(
                title: Text(_rangeText(s, range)),
                trailing: range == _range ? const Icon(Icons.check_rounded, color: _ReportColors.teal) : null,
                onTap: () => Navigator.pop(context, range),
              ),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _range = picked);
  }
}

class ReportsListScreen extends StatelessWidget {
  const ReportsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = _ReportType(context);
    final query = GoRouterState.of(context).uri.queryParameters;
    final records = _filtered(context.watch<ScanController>().records, query);
    final base = _reportsBase(context);
    final back = Directionality.of(context) == TextDirection.rtl ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded;
    return Scaffold(
      backgroundColor: context.page,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              children: [
                IconButton(onPressed: () => context.pop(), icon: Icon(back, size: 18, color: context.ink)),
                Expanded(child: Text(_listTitle(s, query), style: type.section)),
              ],
            ),
            if (records.isEmpty)
              Padding(padding: const EdgeInsets.only(top: 12), child: Text(s.reportsEmpty, style: type.meta))
            else
              for (final record in records) ...[
                _RecentRow(record: record, onTap: () => context.push('$base/item/${record.id}')),
                const Divider(height: 1, color: Color(0xFFEEF2F6)),
              ],
          ],
        ),
      ),
    );
  }
}

class ReportDetailScreen extends StatelessWidget {
  const ReportDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = _ReportType(context);
    final records = context.watch<ScanController>().records;
    ScanRecord? record;
    for (final item in records) {
      if (item.id == id) record = item;
    }
    final back = Directionality.of(context) == TextDirection.rtl ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded;
    return Scaffold(
      backgroundColor: context.page,
      body: SafeArea(
        child: record == null
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(onPressed: () => context.pop(), icon: Icon(back, size: 18, color: context.ink)),
                    Text(s.reportsEmpty, style: type.body),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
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
                  Text(record.preview, style: type.section),
                  const SizedBox(height: 8),
                  Text('${record.kind == 'email' ? s.reportsKindEmail : s.reportsKindLink} · ${_when(context, record.createdAt)}', style: type.meta),
                  const SizedBox(height: 12),
                  ScanResultSummary(record: record),
                  const SizedBox(height: 14),
                  Text(s.scanDisclaimer, style: type.meta),
                ],
              ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.rangeLabel,
    required this.onRange,
    required this.total,
    required this.safe,
    required this.threats,
    required this.emails,
    required this.onTotal,
    required this.onSafe,
    required this.onThreats,
    required this.onEmails,
  });

  final String rangeLabel;
  final VoidCallback onRange;
  final int total;
  final int safe;
  final int threats;
  final int emails;
  final VoidCallback onTotal;
  final VoidCallback onSafe;
  final VoidCallback onThreats;
  final VoidCallback onEmails;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = _ReportType(context);
    return _WhiteCard(
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.verified_user_outlined, color: _ReportColors.teal, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(s.reportsSummary, style: type.section)),
              _RangeButton(label: rangeLabel, onTap: onRange),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _StatTile(icon: Icons.link_rounded, color: const Color(0xFF3B82F6), background: const Color(0xFFEAF3FF), value: '$total', label: s.reportsTotal, onTap: onTotal),
              const SizedBox(width: 8),
              _StatTile(icon: Icons.shield_outlined, color: const Color(0xFF1FA971), background: const Color(0xFFE7F8EF), value: '$safe', label: s.reportsSafe, onTap: onSafe),
              const SizedBox(width: 8),
              _StatTile(icon: Icons.warning_amber_rounded, color: const Color(0xFFE2556A), background: const Color(0xFFFDECEE), value: '$threats', label: s.reportsThreats, onTap: onThreats),
              const SizedBox(width: 8),
              _StatTile(icon: Icons.mail_outline_rounded, color: const Color(0xFF7C6BF2), background: const Color(0xFFF1EEFF), value: '$emails', label: s.reportsEmailScans, onTap: onEmails),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThreatCard extends StatelessWidget {
  const _ThreatCard({required this.buckets, required this.total, required this.rangeLabel, required this.onRange, required this.onBucket});

  final _Buckets buckets;
  final int total;
  final String rangeLabel;
  final VoidCallback onRange;
  final ValueChanged<String> onBucket;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = _ReportType(context);
    final rows = [
      (const Color(0xFFFF5B6E), s.reportsPhishingLinks, buckets.phishing, 'phishing'),
      (const Color(0xFFF5A524), s.reportsMaliciousDomains, buckets.domains, 'domains'),
      (const Color(0xFF3D7DFF), s.reportsSuspiciousEmails, buckets.emails, 'emails'),
    ];
    return _WhiteCard(
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.bar_chart_rounded, color: _ReportColors.teal, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(s.reportsByType, style: type.section)),
              _RangeButton(label: rangeLabel, onTap: onRange),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 118,
                height: 118,
                child: CustomPaint(
                  painter: _DonutPainter(phishing: buckets.phishing, domains: buckets.domains, emails: buckets.emails),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$total', style: type.donutValue),
                        Text(s.reportsThreats, style: type.meta),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    for (final row in rows)
                      InkWell(
                        onTap: () => onBucket(row.$4),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Container(width: 10, height: 10, decoration: BoxDecoration(color: row.$1, shape: BoxShape.circle)),
                              const SizedBox(width: 6),
                              Expanded(child: Text(row.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: type.legend)),
                              Text('${row.$3}', style: type.legend),
                              const SizedBox(width: 8),
                              SizedBox(width: 36, child: Text(_percent(row.$3, total), textAlign: TextAlign.end, style: type.meta)),
                              Icon(Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right_rounded, size: 16, color: const Color(0xFFB0B8C6)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.records, required this.rangeLabel, required this.onRange, required this.onDay});

  final List<ScanRecord> records;
  final String rangeLabel;
  final VoidCallback onRange;
  final ValueChanged<DateTime> onDay;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = _ReportType(context);
    final days = List.generate(7, (index) {
      final day = DateTime.now().subtract(Duration(days: 6 - index));
      final start = DateTime(day.year, day.month, day.day);
      final end = start.add(const Duration(days: 1));
      final count = records.where((item) => !item.createdAt.isBefore(start) && item.createdAt.isBefore(end) && _countsAsThreat(item)).length;
      return (start, count);
    });
    final maxCount = days.fold<int>(1, (max, item) => math.max(max, item.$2));
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.show_chart_rounded, color: _ReportColors.teal, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(s.reportsTrend, style: type.section)),
              _RangeButton(label: rangeLabel, onTap: onRange),
            ],
          ),
          const SizedBox(height: 16),
          if (records.isEmpty)
            Text(s.reportsTrendEmpty, style: type.meta)
          else
            SizedBox(
              height: 120,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in days)
                    Expanded(
                      child: InkWell(
                        onTap: () => onDay(day.$1),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text('${day.$2}', style: type.meta),
                              const SizedBox(height: 4),
                              Container(
                                height: 72 * (day.$2 / maxCount).clamp(0.08, 1),
                                decoration: BoxDecoration(color: const Color(0xFF16CFB6), borderRadius: BorderRadius.circular(8)),
                              ),
                              const SizedBox(height: 6),
                              Text('${day.$1.day}', style: type.meta),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.records, required this.empty, required this.onViewAll, required this.onOpen});

  final List<ScanRecord> records;
  final bool empty;
  final VoidCallback onViewAll;
  final ValueChanged<ScanRecord> onOpen;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = _ReportType(context);
    return _WhiteCard(
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.description_outlined, color: _ReportColors.teal, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(s.reportsRecent, style: type.section)),
              InkWell(
                onTap: onViewAll,
                child: Row(
                  children: [
                    Text(s.reportsViewAll, style: type.viewAll),
                    Icon(Directionality.of(context) == TextDirection.rtl ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded, color: _ReportColors.teal, size: 16),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (empty)
            Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Text(s.reportsEmpty, style: type.meta))
          else
            for (var i = 0; i < records.length; i++) ...[
              _RecentRow(record: records[i], onTap: () => onOpen(records[i])),
              if (i != records.length - 1) Divider(height: 1, color: context.isDark ? const Color(0xFF234448) : const Color(0xFFEEF2F6)),
            ],
        ],
      ),
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.record, required this.onTap});

  final ScanRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = _ReportType(context);
    final email = record.kind == 'email';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Material(
              color: context.wash(email ? const Color(0xFFF1EEFF) : const Color(0xFFEAF3FF), email ? const Color(0xFF7C6BF2) : const Color(0xFF3B82F6)),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(email ? Icons.mail_outline_rounded : Icons.link_rounded, size: 18, color: email ? const Color(0xFF7C6BF2) : const Color(0xFF3B82F6)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(record.preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: type.rowTitle),
                  Text('${email ? s.reportsKindEmail : s.reportsKindLink} · ${_when(context, record.createdAt)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: type.meta),
                ],
              ),
            ),
            const SizedBox(width: 6),
            _StatusChip(level: isPrivateBlock(record) ? 'blocked' : record.level),
            Icon(Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right_rounded, size: 18, color: const Color(0xFFB0B8C6)),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.level});

  final String level;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final blocked = level == 'blocked';
    final unknown = level == 'unknown';
    final threat = level != 'low' && !unknown && !blocked;
    final color = blocked ? const Color(0xFF1D4E89) : unknown ? const Color(0xFF6B7280) : threat ? const Color(0xFFE2556A) : const Color(0xFF1FA971);
    final pastel = blocked ? const Color(0xFFE8F1FB) : unknown ? const Color(0xFFF3F4F6) : threat ? const Color(0xFFFDECEE) : const Color(0xFFE7F8EF);
    final background = context.wash(pastel, color);
    final label = blocked ? s.reportsChipBlocked : unknown ? s.reportsChipUnknown : threat ? s.reportsChipPhishing : s.reportsChipSafe;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
      child: Text(
        label,
        style: TextStyle(fontFamily: Theme.of(context).textTheme.bodyLarge?.fontFamily, fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.color, required this.background, required this.value, required this.label, required this.onTap});

  final IconData icon;
  final Color color;
  final Color background;
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    return Expanded(
      child: Material(
        color: context.wash(background, color),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontFamily: family, fontSize: 18, fontWeight: FontWeight.w800, color: color, height: 1)),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: family, fontSize: 9.5, fontWeight: FontWeight.w500, color: context.muted, height: 1.15)),
          ],
        ),
          ),
        ),
      ),
    );
  }
}

class _TabRow extends StatelessWidget {
  const _TabRow({required this.labels, required this.index, required this.onChanged});

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Padding(
            padding: EdgeInsetsDirectional.only(end: i == labels.length - 1 ? 0 : 6),
            child: InkWell(
              onTap: () => onChanged(i),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: i == index ? _ReportColors.teal : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(fontFamily: family, fontSize: 12.5, fontWeight: FontWeight.w700, color: i == index ? Colors.white : context.ink),
                ),
              ),
            ),
          ),
      ],
      ),
    );
  }
}

class _RangeButton extends StatelessWidget {
  const _RangeButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.calendar_today_outlined, size: 12, color: context.muted),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontFamily: family, fontSize: 11, color: context.muted, fontWeight: FontWeight.w500)),
          Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: context.muted),
        ],
      ),
    );
  }
}

class _WhiteCard extends StatelessWidget {
  const _WhiteCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: const Color(0xFFB7D7EA).withValues(alpha: 0.45), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: child,
    );
  }
}

class _ReportHeader extends StatelessWidget {
  const _ReportHeader({required this.onBack, required this.onBell});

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

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.phishing, required this.domains, required this.emails});

  final int phishing;
  final int domains;
  final int emails;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.butt;
    final total = phishing + domains + emails;
    if (total == 0) {
      canvas.drawArc(rect.deflate(8), 0, math.pi * 2, false, paint..color = const Color(0xFFE8EEF4));
      return;
    }
    var start = -math.pi / 2;
    final parts = [
      (phishing, const Color(0xFFFF5B6E)),
      (domains, const Color(0xFFF5A524)),
      (emails, const Color(0xFF3D7DFF)),
    ];
    for (final part in parts) {
      if (part.$1 == 0) continue;
      final sweep = part.$1 / total * math.pi * 2;
      final gap = parts.where((item) => item.$1 > 0).length > 1 ? 0.08 : 0.0;
      canvas.drawArc(rect.deflate(8), start, math.max(0, sweep - gap), false, paint..color = part.$2);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.phishing != phishing || oldDelegate.domains != domains || oldDelegate.emails != emails;
  }
}

class _ReportWavePainter extends CustomPainter {
  const _ReportWavePainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(Offset(-size.width * 0.08, size.height * 0.03), size.width * 0.38, Paint()..color = AppColors.decorBlob(dark));
    canvas.drawCircle(Offset(size.width * 0.9, size.height * 0.12), 4, Paint()..color = AppColors.decorSpark(dark));
    final upper = Path()
      ..moveTo(size.width * 0.55, size.height * 0.08)
      ..quadraticBezierTo(size.width * 0.78, size.height * 0.04, size.width, size.height * 0.1);
    canvas.drawPath(upper, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = AppColors.decorLineSoft(dark));
    final line = Path()
      ..moveTo(0, size.height * 0.9)
      ..quadraticBezierTo(size.width * 0.32, size.height * 0.82, size.width * 0.62, size.height * 0.92)
      ..quadraticBezierTo(size.width * 0.84, size.height * 0.98, size.width, size.height * 0.88);
    canvas.drawPath(line, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.4..color = AppColors.decorLine(dark));
    canvas.drawCircle(Offset(size.width * 0.76, size.height * 0.94), 4, Paint()..color = AppColors.decorDot);
  }

  @override
  bool shouldRepaint(covariant _ReportWavePainter oldDelegate) => oldDelegate.dark != dark;
}

class _Buckets {
  int phishing = 0;
  int domains = 0;
  int emails = 0;
  int get total => phishing + domains + emails;
}

_Buckets _buckets(List<ScanRecord> records) {
  final buckets = _Buckets();
  for (final record in records) {
    switch (_bucketName(record)) {
      case 'emails':
        buckets.emails++;
      case 'domains':
        buckets.domains++;
      case 'phishing':
        buckets.phishing++;
    }
  }
  return buckets;
}

bool isPrivateBlock(ScanRecord record) => record.kind == 'link' && (record.level == 'blocked' || record.findings.contains('blockedTarget'));

bool _countsAsThreat(ScanRecord record) => record.level != 'low' && !isPrivateBlock(record);

String? _bucketName(ScanRecord record) {
  if (record.level == 'low' || isPrivateBlock(record)) return null;
  const domainCodes = {'ipHost', 'punycode', 'notHttps', 'userInfo', 'manySubdomains'};
  if (record.kind == 'email') return 'emails';
  if (record.findings.any(domainCodes.contains)) return 'domains';
  return 'phishing';
}

List<ScanRecord> _filtered(List<ScanRecord> records, Map<String, String> query) {
  final range = _Range.values.firstWhere((item) => item.name == query['range'], orElse: () => _Range.week);
  final now = DateTime.now();
  final cutoff = switch (range) {
    _Range.week => now.subtract(const Duration(days: 7)),
    _Range.month => now.subtract(const Duration(days: 30)),
    _Range.all => null,
  };
  final kind = query['kind'] ?? 'all';
  final level = query['level'] ?? 'all';
  final bucket = query['bucket'] ?? 'all';
  final day = _parseDay(query['day']);
  return records.where((item) {
    if (cutoff != null && day == null && item.createdAt.isBefore(cutoff)) return false;
    if (day != null) {
      final local = item.createdAt.toLocal();
      if (local.year != day.year || local.month != day.month || local.day != day.day) return false;
    }
    if (kind == 'link' && item.kind != 'link') return false;
    if (kind == 'email' && item.kind != 'email') return false;
    if (level == 'low' && item.level != 'low') return false;
    if (level == 'threat' && (item.level == 'low' || isPrivateBlock(item))) return false;
    if (bucket != 'all' && _bucketName(item) != bucket) return false;
    return true;
  }).toList();
}

DateTime? _parseDay(String? value) {
  if (value == null || value.isEmpty) return null;
  final parts = value.split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  return DateTime(year, month, day);
}

String _listTitle(S s, Map<String, String> query) {
  return switch (query['bucket']) {
    'phishing' => s.reportsPhishingLinks,
    'domains' => s.reportsMaliciousDomains,
    'emails' => s.reportsSuspiciousEmails,
    _ => switch (query['level']) {
        'low' => s.reportsSafe,
        'threat' => s.reportsThreats,
        _ => query['kind'] == 'email' ? s.reportsEmailScans : s.reportsRecent,
      },
  };
}

String _percent(int part, int total) {
  if (total == 0) return '0%';
  return '${(part / total * 100).round()}%';
}

String _rangeText(S s, _Range range) => switch (range) {
      _Range.week => s.reportsLast7,
      _Range.month => s.reportsLast30,
      _Range.all => s.reportsAllTime,
    };

String _reportsBase(BuildContext context) {
  final path = GoRouterState.of(context).uri.path;
  if (path.startsWith('/app/home')) return '/app/home/reports';
  return '/app/reports';
}

String _when(BuildContext context, DateTime time) {
  final s = context.s;
  final local = time.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  final clock = MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(local));
  if (day == today) return '${s.reportsToday}, $clock';
  if (day == today.subtract(const Duration(days: 1))) return '${s.reportsYesterday}, $clock';
  return '${MaterialLocalizations.of(context).formatShortDate(local)}, $clock';
}

String _finding(S s, String code) {
  return switch (code) {
    'invalidLink' => s.findingInvalidLink,
    'blockedTarget' => s.findingBlockedTarget,
    'notHttps' => s.findingNotHttps,
    'ipHost' => s.findingIpHost,
    'userInfo' => s.findingUserInfo,
    'punycode' => s.findingPunycode,
    'longUrl' => s.findingLongUrl,
    'manySubdomains' => s.findingManySubdomains,
    'shortener' => s.findingShortener,
    'suspiciousWords' => s.findingSuspiciousWords,
    'brandMismatch' => s.findingBrandMismatch,
    'hiddenDestination' => s.findingHiddenDestination,
    'emailUrgency' => s.findingEmailUrgency,
    'emailCredentials' => s.findingEmailCredentials,
    'emailThreat' => s.findingEmailThreat,
    'emailLink' => s.findingEmailLink,
    'safeBrowsingMalware' => s.findingSafeBrowsingMalware,
    'safeBrowsingSocial' => s.findingSafeBrowsingSocial,
    'safeBrowsingUnwanted' => s.findingSafeBrowsingUnwanted,
    'safeBrowsingHarmful' => s.findingSafeBrowsingHarmful,
    'virusTotalMalicious' => s.findingVirusTotalMalicious,
    'virusTotalSuspicious' => s.findingVirusTotalSuspicious,
    _ => code,
  };
}

class _RiskMeter extends StatelessWidget {
  const _RiskMeter({required this.score});

  final int score;

  static const _fills = [Color(0xFF059669), Color(0xFFEAB308), Color(0xFFDC2626)];
  static const _tints = [Color(0xFFD1FAE5), Color(0xFFFEF3C7), Color(0xFFFEE2E2)];
  static const _labels = [Color(0xFF065F46), Color(0xFF92400E), Color(0xFF991B1B)];
  static const _shares = [0.25, 0.35, 0.40];

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    final clamped = score.clamp(0, 100).toDouble();
    final names = [s.scanVerdictSafe, s.scanVerdictCaution, s.scanVerdictDanger];
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 6.0;
        const bar = 8.0;
        const thumb = 26.0;
        final width = constraints.maxWidth;
        final track = width - gap * 2;
        final first = track * _shares[0];
        final second = track * _shares[1];
        final widths = [first, second, track - first - second];
        final rtl = Directionality.of(context) == TextDirection.rtl;
        final along = (clamped / 100) * track;
        var consumed = 0.0;
        var segment = 2;
        var local = widths[2];
        for (var i = 0; i < 3; i++) {
          if (along <= consumed + widths[i] || i == 2) {
            segment = i;
            local = (along - consumed).clamp(0.0, widths[i]);
            break;
          }
          consumed += widths[i];
        }
        final zone = _fills[segment];
        return Column(
          children: [
            SizedBox(
              height: thumb,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: (thumb - bar) / 2,
                    height: bar,
                    child: Row(
                      children: [
                        for (var i = 0; i < 3; i++) ...[
                          if (i > 0) const SizedBox(width: gap),
                          _RiskBand(width: widths[i], height: bar, tint: _tints[i], fill: _fills[i], filled: i < segment ? widths[i] : (i == segment ? local : 0), fromEnd: rtl),
                        ],
                      ],
                    ),
                  ),
                  Positioned(
                    left: _thumbLeft(widths, gap, segment, local, rtl, thumb, width),
                    top: 0,
                    child: Container(
                      width: thumb,
                      height: thumb,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: zone, width: 2.5),
                        boxShadow: [BoxShadow(color: zone.withValues(alpha: 0.28), blurRadius: 8, offset: const Offset(0, 2))],
                      ),
                      child: Text('${clamped.round()}', style: TextStyle(fontFamily: family, color: zone, fontSize: 11, fontWeight: FontWeight.w800, height: 1)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: gap),
                  SizedBox(
                    width: widths[i],
                    child: Text(
                      names[i],
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontFamily: family, color: _labels[i].withValues(alpha: i == segment ? 1 : 0.45), fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }

  double _thumbLeft(List<double> widths, double gap, int segment, double local, bool rtl, double thumb, double width) {
    var start = 0.0;
    if (!rtl) {
      for (var i = 0; i < segment; i++) {
        start += widths[i] + gap;
      }
      start += local;
    } else {
      for (var i = 2; i > segment; i--) {
        start += widths[i] + gap;
      }
      start += widths[segment] - local;
    }
    return (start - thumb / 2).clamp(0.0, width - thumb);
  }
}

class _RiskBand extends StatelessWidget {
  const _RiskBand({required this.width, required this.height, required this.tint, required this.fill, required this.filled, required this.fromEnd});

  final double width;
  final double height;
  final Color tint;
  final Color fill;
  final double filled;
  final bool fromEnd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: Stack(
          children: [
            ColoredBox(color: tint, child: const SizedBox.expand()),
            Align(
              alignment: fromEnd ? Alignment.centerRight : Alignment.centerLeft,
              child: SizedBox(width: filled, height: height, child: ColoredBox(color: fill)),
            ),
          ],
        ),
      ),
    );
  }
}

class ScanResultSummary extends StatefulWidget {
  const ScanResultSummary({super.key, required this.record});

  final ScanRecord record;

  @override
  State<ScanResultSummary> createState() => _ScanResultSummaryState();
}

class _ScanResultSummaryState extends State<ScanResultSummary> {
  bool _open = false;
  bool _answered = false;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final record = widget.record;
    final scans = context.watch<ScanController>();
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    final privateBlock = isPrivateBlock(record);
    final (word, color) = privateBlock ? (s.scanVerdictBlocked, const Color(0xFF1D4E89)) : _verdict(s, record.level);
    final hasDetails = !privateBlock && (record.summary.isNotEmpty || record.providers.isNotEmpty || record.findings.isNotEmpty);
    final confidence = privateBlock ? '' : _confidence(s, record.confidence);
    final address = _emailAddress(record);
    final leftSafe = record.level != 'low' || (record.riskScore != null && record.riskScore! >= 25);
    final blocked = address != null && scans.isBlocked(address);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(word, style: TextStyle(fontFamily: family, color: color, fontWeight: FontWeight.w800, fontSize: 28, height: 1.05)),
        if (!privateBlock) ...[
          const SizedBox(height: 6),
          Text(record.riskScore == null ? s.scanScoreUnavailable : s.scanScoreValue(record.riskScore!), style: TextStyle(fontFamily: family, color: context.ink, fontWeight: FontWeight.w700, fontSize: 16)),
          if (record.riskScore != null) ...[
            const SizedBox(height: 10),
            _RiskMeter(score: record.riskScore!),
            const SizedBox(height: 6),
            Text(s.scanScoreHint, style: TextStyle(fontFamily: family, color: context.muted, fontSize: 13, height: 1.35)),
          ],
        ],
        if (confidence.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(confidence, style: TextStyle(fontFamily: family, color: const Color(0xFF747B8D), fontWeight: FontWeight.w600, fontSize: 13)),
        ],
        const SizedBox(height: 8),
        Text(privateBlock ? s.scanVerdictBlockedBody : _verdictBody(s, record.level), style: TextStyle(fontFamily: family, color: context.muted, fontSize: 14.5, height: 1.4)),
        const SizedBox(height: 6),
        Text(
          '${s.scanAnalysisStatusLabel}: ${privateBlock ? s.scanAnalysisBlocked : _analysisStatusLabel(s, analysisStatusOf(record.providers))}',
          style: TextStyle(fontFamily: family, color: const Color(0xFF747B8D), fontWeight: FontWeight.w600, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            style: TextStyle(fontFamily: family, color: context.ink, fontSize: 14, height: 1.4, fontWeight: FontWeight.w600),
            children: [
              TextSpan(text: '${s.scanAdviceLabel}: ', style: TextStyle(fontWeight: FontWeight.w800, color: privateBlock ? const Color(0xFF1D4E89) : const Color(0xFF991B1B))),
              TextSpan(text: privateBlock ? s.scanAdviceBlocked : _advice(s, record.level, record.providers)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(s.scanNotAGuarantee, style: TextStyle(fontFamily: family, color: const Color(0xFF747B8D), fontSize: 12.5, height: 1.35)),
        if (leftSafe && address != null) ...[
          const SizedBox(height: 10),
          Text(s.scanBlockPrompt, style: TextStyle(fontFamily: family, color: context.muted, fontSize: 13.5, height: 1.35)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await scans.setBlocked(address, false);
                    if (mounted) setState(() => _answered = true);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0E6B73),
                    side: const BorderSide(color: Color(0xFF0E6B73)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  ),
                  child: Text(s.scanDontBlockAction, style: TextStyle(fontFamily: family, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: () async {
                    await scans.setBlocked(address, true);
                    if (mounted) setState(() => _answered = true);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF991B1B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  ),
                  child: Text(s.scanBlockAction, style: TextStyle(fontFamily: family, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
          if (blocked || _answered) ...[
            const SizedBox(height: 8),
            Text(blocked ? s.scanBlockedDone : s.scanNotBlockedDone, style: TextStyle(fontFamily: family, color: blocked ? (context.isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B)) : context.ink, fontSize: 13, height: 1.35)),
          ],
        ],
        if (hasDetails)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() => _open = !_open),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF0E6B73),
                padding: const EdgeInsets.symmetric(vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                alignment: AlignmentDirectional.centerStart,
              ),
              child: Text(_open ? s.scanReadLess : s.scanReadMore, style: TextStyle(fontFamily: family, fontWeight: FontWeight.w700, fontSize: 14)),
            ),
          ),
        if (_open) ...[
          if (record.summary.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(record.summary, style: TextStyle(fontFamily: family, color: context.ink, fontSize: 13.5, height: 1.4)),
            ),
          if (record.providers.isNotEmpty) TransparentProviderSections(record: record),
          if (record.providers.isNotEmpty && record.providers.every((item) => item['status'] == 'unavailable'))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(s.scanProvidersUnavailable, style: TextStyle(fontFamily: family, color: context.muted, fontSize: 12.5, height: 1.35)),
            ),
          if (record.findings.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final code in record.findings)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• ${_finding(s, code)}', style: TextStyle(fontFamily: family, color: context.ink, fontSize: 13.5, height: 1.35)),
              ),
          ],
        ],
      ],
    );
  }
}

String _advice(S s, String level, List<Map<String, String>> providers) {
  final rows = aiProviders(providers);
  final fromAi = rows.isEmpty ? '' : (rows.first['recommended_action'] ?? '').trim();
  if (fromAi.isNotEmpty) return fromAi;
  return switch (level) {
    'high' => s.scanAdviceDanger,
    'caution' => s.scanAdviceCaution,
    'unknown' => s.scanAdviceUnknown,
    _ => s.scanAdviceSafe,
  };
}

String _analysisStatusLabel(S s, AnalysisStatus status) {
  return switch (status) {
    AnalysisStatus.complete => s.scanAnalysisComplete,
    AnalysisStatus.partial => s.scanAnalysisPartial,
    AnalysisStatus.failed => s.scanAnalysisFailed,
    AnalysisStatus.unknown => s.scanAnalysisUnknown,
  };
}

String? _emailAddress(ScanRecord record) {
  if (record.kind != 'email') return null;
  final text = record.preview.trim();
  if (text.endsWith('…') || text.contains(RegExp(r'\s'))) return null;
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) return null;
  return text.toLowerCase();
}

(String, Color) _verdict(S s, String level) {
  return switch (level) {
    'high' => (s.scanVerdictDanger, const Color(0xFF991B1B)),
    'caution' => (s.scanVerdictCaution, const Color(0xFF92400E)),
    'unknown' => (s.scanVerdictUnknown, const Color(0xFF747B8D)),
    _ => (s.scanVerdictSafe, const Color(0xFF065F46)),
  };
}

String _confidence(S s, String confidence) {
  return switch (confidence) {
    'High' => s.scanConfidenceHigh,
    'Medium' => s.scanConfidenceMedium,
    'Low' => s.scanConfidenceLow,
    'None' => s.scanConfidenceNone,
    _ => '',
  };
}

String _verdictBody(S s, String level) {
  return switch (level) {
    'high' => s.scanVerdictDangerBody,
    'caution' => s.scanVerdictCautionBody,
    'unknown' => s.scanVerdictUnknownBody,
    _ => s.scanVerdictSafeBody,
  };
}

class TransparentProviderSections extends StatelessWidget {
  const TransparentProviderSections({super.key, required this.record});

  final ScanRecord record;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    if (record.providers.isEmpty) return const SizedBox.shrink();
    final sections = <(String, List<Map<String, String>>)>[
      (s.scanSectionThreatIntel, threatIntelProviders(record.providers)),
      (s.scanSectionDomain, domainProviders(record.providers)),
      (s.scanSectionAi, aiProviders(record.providers)),
      (s.scanSectionOther, otherProviders(record.providers)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final section in sections)
          if (section.$2.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(section.$1, style: const TextStyle(color: Color(0xFF0E6B73), fontWeight: FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 4),
            for (final item in section.$2) _ProviderBlock(item: item),
          ],
      ],
    );
  }
}

class _ProviderBlock extends StatelessWidget {
  const _ProviderBlock({required this.item});

  final Map<String, String> item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final status = item['status'] ?? '';
    final line = _providerLine(s, item);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_providerName(s, item['name'] ?? '')} · ${_providerStatus(s, status)}',
            style: TextStyle(color: context.ink, fontWeight: FontWeight.w600, fontSize: 13.5),
          ),
          if (line.isNotEmpty)
            Text(line, style: TextStyle(color: context.muted, fontSize: 13, height: 1.35)),
          if (status == 'no_detection')
            Text(s.providerNoDetectionCaveat, style: const TextStyle(color: Color(0xFF747B8D), fontSize: 12, height: 1.3)),
          if (!providerLooksSuccessfulSafe(item) && (status == 'error' || status == 'unavailable'))
            Text(s.scanAdviceUnknown, style: const TextStyle(color: Color(0xFF92400E), fontSize: 12, height: 1.3)),
        ],
      ),
    );
  }
}

String _providerName(S s, String name) {
  return switch (name) {
    'virustotal' => s.providerVirusTotal,
    'safe_browsing' => s.providerSafeBrowsing,
    'whois' => s.providerWhois,
    'qwen' => s.providerLocalModel,
    'page' => s.providerPage,
    _ => name,
  };
}

String _providerStatus(S s, String status) {
  return switch (status) {
    'malicious' => s.providerStatusMalicious,
    'suspicious' => s.providerStatusSuspicious,
    'no_detection' => s.providerStatusNoDetection,
    'ok' => s.providerStatusOk,
    'opened' => s.providerStatusOpened,
    'error' => s.providerStatusError,
    'skipped' => s.providerStatusSkipped,
    'pending' => s.providerStatusPending,
    _ => s.providerStatusUnavailable,
  };
}

String _providerLine(S s, Map<String, String> item) {
  final parts = <String>[];
  if (['malicious', 'suspicious', 'harmless', 'undetected'].any((key) => (item[key] ?? '').isNotEmpty)) {
    parts.add(s.providerEngines(item['harmless'] ?? '0', item['malicious'] ?? '0', item['suspicious'] ?? '0', item['undetected'] ?? '0'));
  }
  if ((item['phishing_probability'] ?? '').isNotEmpty) parts.add(s.providerPhishingProbability(item['phishing_probability']!));
  if ((item['indicators'] ?? '').isNotEmpty) parts.add('${s.providerIndicatorsLabel}: ${item['indicators']}');
  if ((item['explanation'] ?? '').isNotEmpty) parts.add('${s.providerExplanationLabel}: ${item['explanation']}');
  if ((item['recommended_action'] ?? '').isNotEmpty) parts.add('${s.providerRecommendedActionLabel}: ${item['recommended_action']}');
  if ((item['status_code'] ?? '').isNotEmpty) parts.add(s.providerHttpStatus(item['status_code']!));
  if ((item['title'] ?? '').isNotEmpty) parts.add(item['title']!);
  if ((item['final_url'] ?? '').isNotEmpty) parts.add(item['final_url']!);
  if (item['password_form'] == 'yes') parts.add(s.providerPasswordForm);
  if ((item['registrar'] ?? '').isNotEmpty) parts.add(s.providerRegistrar(item['registrar']!));
  if ((item['registered'] ?? '').isNotEmpty) parts.add(s.providerRegistered(item['registered']!));
  if ((item['expires'] ?? '').isNotEmpty) parts.add(s.providerExpires(item['expires']!));
  if ((item['age_days'] ?? '').isNotEmpty) parts.add(s.providerAge(item['age_days']!));
  if ((item['threats'] ?? '').isNotEmpty) parts.add(item['threats']!);
  return parts.join('\n');
}

class _ReportColors {
  static const navy = Color(0xFF182044);
  static const teal = Color(0xFF14CDB6);
}

class _ReportType {
  _ReportType(BuildContext context)
      : family = Theme.of(context).textTheme.bodyLarge?.fontFamily,
        ink = context.ink,
        navy = context.isDark ? const Color(0xFFE5E7EB) : _ReportColors.navy,
        muted = context.muted;

  final String? family;
  final Color ink;
  final Color navy;
  final Color muted;

  TextStyle _style(double size, FontWeight weight, Color color, {double height = 1.2}) {
    return TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, color: color, height: height);
  }

  TextStyle get title => _style(30, FontWeight.w800, ink, height: 1);
  TextStyle get section => _style(15, FontWeight.w800, ink);
  TextStyle get meta => _style(11, FontWeight.w400, muted);
  TextStyle get legend => _style(12, FontWeight.w500, navy);
  TextStyle get rowTitle => _style(13, FontWeight.w700, ink);
  TextStyle get viewAll => _style(12.5, FontWeight.w600, _ReportColors.teal);
  TextStyle get donutValue => _style(22, FontWeight.w800, ink, height: 1);
  TextStyle get body => _style(14.5, FontWeight.w400, navy, height: 1.4);
}
