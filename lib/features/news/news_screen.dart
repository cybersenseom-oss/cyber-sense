import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme/app_colors.dart';
import '../../core/extensions/context_x.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/widgets/app_chrome.dart';
import '../../core/widgets/brand.dart';
import '../../state/intel_controller.dart';
import 'news_catalog.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  final _page = PageController();
  final _search = TextEditingController();
  int _index = 0;
  String? _language;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';
    if (_language == code) return;
    _language = code;
    final intel = context.read<IntelController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) intel.loadSecurity(code);
    });
  }

  @override
  void dispose() {
    _page.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final intel = context.watch<IntelController>();
    final articles = intel.securityItems.map((item) => _fromFeed(s, item)).toList();
    final featured = articles.take(3).toList();
    final latest = articles.length > 3 ? articles.skip(3).toList() : articles;
    final type = _NewsType(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.overlay,
      child: Scaffold(
        backgroundColor: context.page,
        body: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _NewsWavePainter(dark: context.isDark))),
            SafeArea(
              bottom: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
                children: [
                  _NewsHeader(
                    onBack: () => context.canPop() ? context.pop() : context.go('/app/home'),
                    onBell: () => openActivity(context),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.newsScreenTitle, style: type.title),
                            const SizedBox(height: 6),
                            Text(s.newsScreenIntro, style: type.intro),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const _NewspaperArt(),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _search,
                    style: context.fieldStyle(),
                    cursorColor: context.ink,
                    onSubmitted: (value) {
                      intel.securitySearch = value;
                      intel.securityPage = 1;
                      intel.loadSecurity();
                    },
                    decoration: InputDecoration(hintText: s.intelSearch, filled: true, fillColor: context.card, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16))),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final chip in _feedChips(s))
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 6),
                            child: ChoiceChip(
                              label: Text(chip.$2),
                              selected: intel.securityChip == chip.$1,
                              onSelected: (_) {
                                intel.securityChip = chip.$1;
                                intel.securityPage = 1;
                                intel.loadSecurity();
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (intel.loading) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(color: _NewsColors.teal))),
                  if (intel.error == 'offline') Text(s.intelOffline, style: type.intro),
                  if (intel.error == 'failed') Text(s.intelError, style: type.intro),
                  if (!intel.loading && intel.error == null && articles.isEmpty) Text(s.intelEmpty, style: type.intro),
                  const SizedBox(height: 16),
                  if (featured.isNotEmpty) SizedBox(
                    height: 168,
                    child: PageView.builder(
                      controller: _page,
                      itemCount: featured.length,
                      onPageChanged: (value) => setState(() => _index = value),
                      itemBuilder: (context, index) {
                        final article = featured[index];
                        return _FeaturedCard(
                          article: article,
                          category: _sourceLabel(s, article),
                          onTap: () => context.push('/app/news/article/${article.id}'),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < featured.length; i++)
                        Container(
                          width: i == _index ? 7 : 6,
                          height: 6,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i == _index ? _NewsColors.teal : _NewsColors.dot,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: Text(s.newsLatest, style: type.section)),
                      InkWell(
                        onTap: () {
                          intel.securityChip = 'all';
                          intel.securityPage = 1;
                          intel.loadSecurity();
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(s.newsViewAll, style: type.viewAll),
                              const SizedBox(width: 2),
                              Icon(
                                Directionality.of(context) == TextDirection.rtl ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                                color: _NewsColors.teal,
                                size: 16,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final article in latest) ...[
                    _ArticleCard(article: article, onTap: () => context.push('/app/news/article/${article.id}')),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 56),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NewsListScreen extends StatelessWidget {
  const NewsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = _NewsType(context);
    final articles = sampleNews(s);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.overlay,
      child: Scaffold(
        backgroundColor: context.page,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: Icon(
                      Directionality.of(context) == TextDirection.rtl ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: context.ink,
                    ),
                  ),
                  Expanded(child: Text(s.newsAllTitle, style: type.section)),
                ],
              ),
              const SizedBox(height: 8),
              for (final article in articles) ...[
                _ArticleCard(article: article, onTap: () => context.push('/app/news/article/${article.id}')),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class NewsArticleScreen extends StatelessWidget {
  const NewsArticleScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final type = _NewsType(context);
    final raw = context.watch<IntelController>().securityItem(id);
    final article = raw == null ? null : _fromFeed(s, raw);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.overlay,
      child: Scaffold(
        backgroundColor: context.page,
        body: SafeArea(
          child: article == null
              ? Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: context.ink),
                      ),
                      Text(s.newsMissing, style: type.intro),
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
                        icon: Icon(
                          Directionality.of(context) == TextDirection.rtl ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: context.ink,
                        ),
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: _NewsImage(article.image),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: _NewsColors.teal, borderRadius: BorderRadius.circular(20)),
                        child: Text(s.newsCategory, style: type.badge),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(article.title, style: type.section.copyWith(height: 1.25)),
                    const SizedBox(height: 8),
                    _MetaRow(source: article.source, date: article.date, light: false),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFFE6FAF6), borderRadius: BorderRadius.circular(14)),
                      child: Text(article.sourceType == 'admin' ? s.newsSourceAdmin : s.intelExternal, style: type.intro),
                    ),
                    const SizedBox(height: 14),
                    Text(article.body, style: type.body),
                    if (article.link.startsWith('http')) ...[
                      const SizedBox(height: 12),
                      TextButton(onPressed: () => _openExternal(article.link), child: Text(s.intelReadMore)),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

class _NewsHeader extends StatelessWidget {
  const _NewsHeader({required this.onBack, required this.onBell});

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

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.article, required this.category, required this.onTap});

  final NewsArticle article;
  final String category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = _NewsType(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: const Color(0xFF10243F).withValues(alpha: 0.16), blurRadius: 16, offset: const Offset(0, 8))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _NewsImage(article.image),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x14000000), Color(0x66001428), Color(0xD0101828)],
                      stops: [0.15, 0.5, 1],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: _NewsColors.teal, borderRadius: BorderRadius.circular(20)),
                        child: Text(category, style: type.badge),
                      ),
                      const Spacer(),
                      Text(article.title, style: type.featured),
                      const SizedBox(height: 6),
                      _MetaRow(source: article.source, date: article.date, light: true),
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

class _ArticleCard extends StatelessWidget {
  const _ArticleCard({required this.article, required this.onTap});

  final NewsArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = _NewsType(context);
    return Material(
      color: context.card,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: context.card,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: const Color(0xFFB7D7EA).withValues(alpha: 0.45), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(width: 92, height: 64, child: _NewsImage(article.image)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(article.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: type.cardTitle),
                      if (article.body.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(article.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: type.intro.copyWith(fontSize: 12)),
                      ],
                      const SizedBox(height: 4),
                      Text('${_sourceLabel(context.s, article)} · ${_categoryLabel(context.s, article.category)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: type.intro.copyWith(fontSize: 11)),
                      const SizedBox(height: 2),
                      _MetaRow(source: article.source, date: article.date, light: false),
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

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.source, required this.date, required this.light});

  final String source;
  final String date;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final color = light ? const Color(0xFFE7EEF6) : _NewsColors.meta;
    final style = TextStyle(fontFamily: Theme.of(context).textTheme.bodyLarge?.fontFamily, fontSize: light ? 11 : 11, fontWeight: FontWeight.w400, color: color, height: 1.2);
    return Row(
      children: [
        Icon(Icons.calendar_today_outlined, size: 12, color: color),
        const SizedBox(width: 4),
        Flexible(child: Text(source, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Text('•', style: style),
        ),
        Text(date, style: style),
      ],
    );
  }
}

class _NewsImage extends StatelessWidget {
  const _NewsImage(this.asset);

  final String asset;

  @override
  Widget build(BuildContext context) {
    if (asset.startsWith('https://')) {
      return Image.network(
        asset,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF10243A), child: Center(child: Icon(Icons.shield_outlined, color: Color(0xFF15D3B8)))),
      );
    }
    return Image.asset(
      asset,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) => const ColoredBox(
        color: Color(0xFF10243A),
        child: Center(child: Icon(Icons.shield_outlined, color: Color(0xFF15D3B8))),
      ),
    );
  }
}

class _NewspaperArt extends StatelessWidget {
  const _NewspaperArt();

  @override
  Widget build(BuildContext context) {
    final family = Theme.of(context).textTheme.bodyLarge?.fontFamily;
    return SizedBox(
      width: 118,
      height: 96,
      child: Transform.rotate(
        angle: 0.08,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: context.isDark ? const [Color(0xFF12343A), Color(0xFF0E2A2E)] : const [Color(0xFFF7FFFD), Color(0xFFD9F8F2)],
            ),
            border: Border.all(color: const Color(0xFF7EE0D4), width: 1.4),
            boxShadow: [BoxShadow(color: const Color(0xFF7EE0D4).withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 8))],
          ),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'NEWS',
                  style: TextStyle(fontFamily: family, color: _NewsColors.teal, fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: 0.4),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(color: context.isDark ? const Color(0xFF1A4A46) : const Color(0xFFBFF3EC), borderRadius: BorderRadius.circular(4)),
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Column(
                      children: [
                        _PaperLine(widthFactor: 1),
                        SizedBox(height: 4),
                        _PaperLine(widthFactor: 0.8),
                        SizedBox(height: 4),
                        _PaperLine(widthFactor: 0.55),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const _PaperLine(widthFactor: 1),
              const SizedBox(height: 4),
              const _PaperLine(widthFactor: 0.72),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaperLine extends StatelessWidget {
  const _PaperLine({required this.widthFactor});

  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: widthFactor,
        child: Container(height: 3, decoration: BoxDecoration(color: context.isDark ? const Color(0xFF1C6A64) : const Color(0xFF8FE3D8), borderRadius: BorderRadius.circular(2))),
      ),
    );
  }
}

class _NewsWavePainter extends CustomPainter {
  const _NewsWavePainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(Offset(-size.width * 0.08, size.height * 0.04), size.width * 0.42, Paint()..color = AppColors.decorBlob(dark));
    canvas.drawCircle(Offset(size.width * 0.92, size.height * 0.13), 4, Paint()..color = AppColors.decorSpark(dark));
    final upper = Path()
      ..moveTo(size.width * 0.55, size.height * 0.02)
      ..quadraticBezierTo(size.width * 0.78, size.height * 0.08, size.width, size.height * 0.05);
    canvas.drawPath(upper, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = AppColors.decorLineSoft(dark));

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

    canvas.drawPath(band(size.height * 0.78, 16), Paint()..color = AppColors.decorBand(dark));
    canvas.drawPath(band(size.height * 0.86, 12), Paint()..color = AppColors.decorBandSoft(dark));
    final line = Path()
      ..moveTo(0, size.height * 0.84)
      ..quadraticBezierTo(size.width * 0.32, size.height * 0.76, size.width * 0.62, size.height * 0.86)
      ..quadraticBezierTo(size.width * 0.84, size.height * 0.93, size.width, size.height * 0.82);
    canvas.drawPath(line, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.4..color = AppColors.decorLine(dark));
    canvas.drawCircle(Offset(size.width * 0.78, size.height * 0.88), 4, Paint()..color = AppColors.decorDot);
  }

  @override
  bool shouldRepaint(covariant _NewsWavePainter oldDelegate) => oldDelegate.dark != dark;
}

Future<void> _openExternal(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http') || uri.host.isEmpty) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

NewsArticle _fromFeed(S s, Map<String, dynamic> item) {
  final published = DateTime.tryParse('${item['published_at'] ?? ''}');
  return NewsArticle(
    id: '${item['id']}',
    image: '${item['image_url'] ?? ''}',
    title: '${item['title'] ?? ''}',
    source: '${item['source_name'] ?? ''}',
    date: published == null ? '' : '${published.year}-${published.month.toString().padLeft(2, '0')}-${published.day.toString().padLeft(2, '0')}',
    body: '${item['description'] ?? ''}',
    language: '${item['original_language'] ?? ''}',
    category: '${item['category'] ?? ''}',
    sourceType: '${item['source_type'] ?? ''}',
    link: '${item['article_url'] ?? ''}',
  );
}

List<(String, String)> _feedChips(S s) {
  return [
    ('all', s.intelFilterAll),
    ('cyber', s.intelFilterCyber),
    ('technology', s.intelFilterTech),
    ('ai', s.intelFilterAi),
    ('vulnerabilities', s.intelFilterVulns),
  ];
}

String _sourceLabel(S s, NewsArticle article) => article.sourceType == 'admin' ? s.newsSourceAdmin : s.newsSourceExternal;

String _categoryLabel(S s, String code) {
  return switch (code) {
    'admin' => s.newsSourceAdmin,
    'ransomware' => s.catRansomware,
    'artificial_intelligence' => s.catAi,
    'technology' => s.catTech,
    'vulnerabilities' => s.catVuln,
    'malware' => s.catMalware,
    'phishing' => s.catPhishing,
    _ => s.catCyber,
  };
}

class _NewsColors {
  static const navy = Color(0xFF1B2445);
  static const teal = Color(0xFF15D3B8);
  static const meta = Color(0xFF747B8D);
  static const dot = Color(0xFFDDE1E7);
}

class _NewsType {
  _NewsType(BuildContext context)
      : family = Theme.of(context).textTheme.bodyLarge?.fontFamily,
        ink = context.ink,
        navy = context.isDark ? const Color(0xFFE5E7EB) : _NewsColors.navy;

  final String? family;
  final Color ink;
  final Color navy;

  TextStyle _style(double size, FontWeight weight, Color color, {double height = 1.3}) {
    return TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, color: color, height: height);
  }

  TextStyle get title => _style(28, FontWeight.w800, ink, height: 1.05);
  TextStyle get intro => _style(13.5, FontWeight.w400, navy, height: 1.35);
  TextStyle get section => _style(18, FontWeight.w800, ink, height: 1.15);
  TextStyle get viewAll => _style(13, FontWeight.w600, _NewsColors.teal, height: 1);
  TextStyle get featured => _style(16.5, FontWeight.w800, Colors.white, height: 1.2);
  TextStyle get badge => _style(11, FontWeight.w600, Colors.white, height: 1);
  TextStyle get cardTitle => _style(13.5, FontWeight.w800, ink, height: 1.25);
  TextStyle get body => _style(14.5, FontWeight.w400, navy, height: 1.45);
}
