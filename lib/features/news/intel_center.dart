import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/extensions/context_x.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/widgets/app_chrome.dart';
import '../../features/news/intel_filters.dart';
import '../../state/intel_controller.dart';

class IntelCenter extends StatefulWidget {
  const IntelCenter({super.key});

  @override
  State<IntelCenter> createState() => _IntelCenterState();
}

class _IntelCenterState extends State<IntelCenter> {
  int _tab = 0;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (mounted) context.read<IntelController>().loadNews();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final intel = context.watch<IntelController>();
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    return AppPageShell(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const AppPageHeader(),
          const SizedBox(height: 8),
          Text(s.newsScreenTitle, style: TextStyle(fontFamily: family, color: context.ink, fontWeight: FontWeight.w800, fontSize: 28)),
          const SizedBox(height: 6),
          Text(s.intelExternal, style: TextStyle(fontFamily: family, color: context.muted, fontSize: 13.5, height: 1.35)),
          const SizedBox(height: 12),
          _Stats(stats: intel.stats),
          const SizedBox(height: 12),
          Row(
            children: [
              _TabButton(label: s.intelTabNews, selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
              const SizedBox(width: 8),
              _TabButton(
                label: s.intelTabVulns,
                selected: _tab == 1,
                onTap: () {
                  setState(() => _tab = 1);
                  context.read<IntelController>().loadVulnerabilities();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_tab == 0) ..._news(context, intel, family) else ..._vulns(context, intel, family),
        ],
      ),
    );
  }

  List<Widget> _news(BuildContext context, IntelController intel, String? family) {
    final s = context.s;
    return [
      TextField(
        controller: _search,
        style: context.fieldStyle(),
        cursorColor: context.ink,
        onSubmitted: (value) {
          intel.query = value;
          intel.page = 1;
          intel.loadNews();
        },
        decoration: _field(context, s.intelSearch),
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 36,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final chip in _chips(s))
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: ChoiceChip(
                  label: Text(chip.$2),
                  selected: intel.chip == chip.$1,
                  onSelected: (_) {
                    intel.chip = chip.$1;
                    intel.page = 1;
                    intel.loadNews();
                  },
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          TextButton(
            onPressed: () {
              intel.sort = intel.sort == 'newest' ? 'oldest' : 'newest';
              intel.page = 1;
              intel.loadNews();
            },
            child: Text(intel.sort == 'newest' ? s.intelSortNewest : s.intelSortOldest),
          ),
          const Spacer(),
          TextButton(onPressed: intel.loading ? null : intel.refreshNews, child: Text(s.intelRefresh)),
        ],
      ),
      if (intel.loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: _teal))),
      if (intel.error == 'offline') Text(s.intelOffline, style: TextStyle(fontFamily: family, color: context.muted)),
      if (intel.error == 'failed') Text(s.intelError, style: TextStyle(fontFamily: family, color: const Color(0xFF991B1B))),
      if (!intel.loading && intel.error == null && intel.articles.isEmpty) Text(s.intelEmpty, style: TextStyle(fontFamily: family, color: context.muted)),
      for (final article in intel.articles) _ArticleTile(article: article, onTap: () => context.push('/app/news/article/${article['id']}')),
      _Pager(
        page: intel.page,
        total: intel.total,
        onPrevious: intel.page > 1
            ? () {
                intel.page -= 1;
                intel.loadNews();
              }
            : null,
        onNext: intel.page < pageCount(intel.total, 20)
            ? () {
                intel.page += 1;
                intel.loadNews();
              }
            : null,
      ),
    ];
  }

  List<Widget> _vulns(BuildContext context, IntelController intel, String? family) {
    final s = context.s;
    return [
      TextField(
        style: context.fieldStyle(),
        cursorColor: context.ink,
        onSubmitted: (value) {
          intel.vulnQuery = value;
          intel.vulnPage = 1;
          intel.loadVulnerabilities();
        },
        decoration: _field(context, s.intelSearch),
      ),
      const SizedBox(height: 8),
      Text(s.intelEpssNote, style: TextStyle(fontFamily: family, color: context.muted, fontSize: 12.5, height: 1.35)),
      const SizedBox(height: 8),
      if (intel.loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: _teal))),
      if (intel.error == 'offline') Text(s.intelOffline, style: TextStyle(fontFamily: family, color: context.muted)),
      if (intel.error == 'failed') Text(s.intelError, style: TextStyle(fontFamily: family, color: const Color(0xFF991B1B))),
      if (!intel.loading && intel.error == null && intel.vulnerabilities.isEmpty) Text(s.intelEmpty, style: TextStyle(fontFamily: family, color: context.muted)),
      for (final item in intel.vulnerabilities) _VulnTile(item: item, onTap: () => context.push('/app/news/cve/${item['cve_id']}')),
      _Pager(
        page: intel.vulnPage,
        total: intel.vulnTotal,
        onPrevious: intel.vulnPage > 1
            ? () {
                intel.vulnPage -= 1;
                intel.loadVulnerabilities();
              }
            : null,
        onNext: intel.vulnPage < pageCount(intel.vulnTotal, 20)
            ? () {
                intel.vulnPage += 1;
                intel.loadVulnerabilities();
              }
            : null,
      ),
    ];
  }
}

class IntelArticleScreen extends StatefulWidget {
  const IntelArticleScreen({super.key, required this.id});

  final String id;

  @override
  State<IntelArticleScreen> createState() => _IntelArticleScreenState();
}

class _IntelArticleScreenState extends State<IntelArticleScreen> {
  Map<String, dynamic>? _article;
  bool _failed = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    try {
      final article = await context.read<IntelController>().article(widget.id);
      if (mounted) setState(() { _article = article; _loading = false; _failed = article == null; });
    } catch (_) {
      if (mounted) setState(() { _failed = true; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    final article = _article;
    return AppPageShell(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const AppPageHeader(showBell: false),
          if (_loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: _teal))),
          if (!_loading && article == null) Padding(padding: const EdgeInsets.only(top: 24), child: Text(_failed ? s.intelError : s.newsMissing, style: TextStyle(fontFamily: family, color: context.muted))),
          if (article != null) ...[
            Text('${article['title']}', style: TextStyle(fontFamily: family, color: context.ink, fontWeight: FontWeight.w800, fontSize: 22, height: 1.25)),
            const SizedBox(height: 8),
            Text('${article['source_name']} · ${_language(s, '${article['original_language']}')} · ${_category(s, '${article['category']}')}', style: TextStyle(fontFamily: family, color: _meta, fontSize: 13)),
            const SizedBox(height: 8),
            Text(s.intelExternal, style: TextStyle(fontFamily: family, color: context.muted, fontSize: 13, height: 1.35)),
            const SizedBox(height: 12),
            Text('${article['description']}', style: TextStyle(fontFamily: family, color: context.muted, fontSize: 15, height: 1.45)),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => _open('${article['article_url']}'), child: Text(s.intelReadMore)),
          ],
        ],
      ),
    );
  }
}

class IntelCveScreen extends StatefulWidget {
  const IntelCveScreen({super.key, required this.cveId});

  final String cveId;

  @override
  State<IntelCveScreen> createState() => _IntelCveScreenState();
}

class _IntelCveScreenState extends State<IntelCveScreen> {
  Map<String, dynamic>? _item;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    try {
      final item = await context.read<IntelController>().vulnerability(widget.cveId);
      if (mounted) setState(() => _item = item);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    final item = _item;
    return AppPageShell(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const AppPageHeader(showBell: false),
          if (item == null)
            Padding(padding: const EdgeInsets.only(top: 24), child: Text(_failed ? s.intelError : s.newsMissing, style: TextStyle(fontFamily: family, color: context.muted)))
          else
            _VulnTile(item: item, onTap: () {}),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.stats});

  final Map<String, dynamic> stats;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final tiles = [
      (s.intelStatsArticles, stats['articles']),
      (s.intelStatsCyber, stats['cybersecurity']),
      (s.intelStatsTech, stats['technology']),
      (s.intelStatsCves, stats['vulnerabilities']),
      (s.intelStatsKev, stats['known_exploited']),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final tile in tiles)
          Container(
            width: 104,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: context.fieldFill, borderRadius: BorderRadius.circular(14)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${tile.$2 ?? 0}', style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 18)),
                Text(tile.$1, style: TextStyle(color: context.muted, fontSize: 11, height: 1.2)),
              ],
            ),
          ),
      ],
    );
  }
}

class _ArticleTile extends StatelessWidget {
  const _ArticleTile({required this.article, required this.onTap});

  final Map<String, dynamic> article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    final image = '${article['image_url'] ?? ''}';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (image.startsWith('https://'))
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(image, width: 72, height: 72, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(width: 72, height: 72)),
                ),
              if (image.startsWith('https://')) const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${article['title']}', style: TextStyle(fontFamily: family, color: context.ink, fontWeight: FontWeight.w800, fontSize: 14.5, height: 1.25)),
                    const SizedBox(height: 4),
                    Text('${article['description']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: family, color: context.muted, fontSize: 12.5, height: 1.3)),
                    const SizedBox(height: 6),
                    Text('${article['source_name']} · ${_category(s, '${article['category']}')} · ${_language(s, '${article['original_language']}')}', style: TextStyle(fontFamily: family, color: _meta, fontSize: 11.5)),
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

class _VulnTile extends StatelessWidget {
  const _VulnTile({required this.item, required this.onTap});

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    final severity = '${item['cvss_severity'] ?? ''}'.toUpperCase();
    final exploited = item['is_known_exploited'] == true;
    final epss = item['epss_score'];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('${item['cve_id']}', style: TextStyle(fontFamily: family, color: context.ink, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  if (severity.isNotEmpty) _Severity(severity),
                ],
              ),
              const SizedBox(height: 6),
              Text('${item['description']}', maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: family, color: context.muted, fontSize: 13, height: 1.35)),
              const SizedBox(height: 6),
              Text('${s.intelCvss} ${item['cvss_score'] ?? '—'} · ${s.intelEpss} ${epss == null ? '—' : _percent(epss)}', style: TextStyle(fontFamily: family, color: context.ink, fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(exploited ? s.intelKevYes : s.intelKevNo, style: TextStyle(fontFamily: family, color: exploited ? const Color(0xFF991B1B) : _meta, fontWeight: FontWeight.w700, fontSize: 12.5)),
              if ('${item['vendor'] ?? ''}'.isNotEmpty) Text('${item['vendor']} · ${item['product']}', style: TextStyle(fontFamily: family, color: _meta, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Severity extends StatelessWidget {
  const _Severity(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (label) {
      'CRITICAL' => const Color(0xFF991B1B),
      'HIGH' => const Color(0xFFC2410C),
      'MEDIUM' => const Color(0xFFD97706),
      'LOW' => const Color(0xFF059669),
      _ => const Color(0xFF747B8D),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 11)),
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({required this.page, required this.total, required this.onPrevious, required this.onNext});

  final int page;
  final int total;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        TextButton(onPressed: onPrevious, child: Text(s.intelPrevious)),
        Text('$page / ${pageCount(total, 20)}'),
        TextButton(onPressed: onNext, child: Text(s.intelNext)),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: selected ? (context.isDark ? const Color(0xFF123438) : const Color(0xFFE6FAF6)) : context.card,
          foregroundColor: context.ink,
        ),
        child: Text(label),
      ),
    );
  }
}

InputDecoration _field(BuildContext context, String hint) {
  return InputDecoration(hintText: hint, filled: true, fillColor: context.card, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)));
}

List<(String, String)> _chips(S s) {
  return [
    ('all', s.intelFilterAll),
    ('cyber', s.intelFilterCyber),
    ('technology', s.intelFilterTech),
    ('ai', s.intelFilterAi),
    ('malware', s.intelFilterMalware),
    ('ransomware', s.intelFilterRansomware),
    ('phishing', s.intelFilterPhishing),
    ('vulnerabilities', s.intelFilterVulns),
    ('ar', s.intelFilterArabic),
    ('en', s.intelFilterEnglish),
  ];
}

String _category(S s, String code) {
  return switch (code) {
    'ransomware' => s.catRansomware,
    'zero_day' => s.catZeroDay,
    'phishing' => s.catPhishing,
    'malware' => s.catMalware,
    'data_breaches' => s.catBreach,
    'vulnerabilities' => s.catVuln,
    'cyber_attacks' => s.catAttack,
    'artificial_intelligence' => s.catAi,
    'privacy' => s.catPrivacy,
    'networking' => s.catNetwork,
    'software' => s.catSoftware,
    'technology' => s.catTech,
    _ => s.catCyber,
  };
}

String _language(S s, String code) => code == 'ar' ? s.intelLanguageAr : s.intelLanguageEn;

String _percent(Object value) {
  final number = double.tryParse('$value');
  if (number == null) return '—';
  return '${(number * 100).toStringAsFixed(1)}%';
}

Future<void> _open(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http') || uri.host.isEmpty) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

const _meta = Color(0xFF747B8D);
const _teal = Color(0xFF0E6B73);
