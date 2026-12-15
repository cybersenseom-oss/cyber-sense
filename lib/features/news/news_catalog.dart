import '../../core/localization/generated/app_localizations.dart';

/// Sample articles that match the News screen reference.
/// They are not verified reports and are not loaded from a news service.
class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.image,
    required this.title,
    required this.source,
    required this.date,
    required this.body,
    this.language = '',
    this.category = '',
    this.sourceType = 'admin',
    this.link = '',
  });

  final String id;
  final String image;
  final String title;
  final String source;
  final String date;
  final String body;
  final String language;
  final String category;
  final String sourceType;
  final String link;
}

List<NewsArticle> sampleNews(S s) {
  return [
    NewsArticle(
      id: 'phishing',
      image: 'assets/images/news_featured.jpg',
      title: s.newsPhishingTitle,
      source: s.newsPhishingSource,
      date: s.newsPhishingDate,
      body: s.newsPhishingBody,
    ),
    NewsArticle(
      id: 'update',
      image: 'assets/images/news_update.jpg',
      title: s.newsUpdateTitle,
      source: s.newsUpdateSource,
      date: s.newsUpdateDate,
      body: s.newsUpdateBody,
    ),
    NewsArticle(
      id: 'malware',
      image: 'assets/images/news_malware.jpg',
      title: s.newsMalwareTitle,
      source: s.newsMalwareSource,
      date: s.newsMalwareDate,
      body: s.newsMalwareBody,
    ),
    NewsArticle(
      id: 'cloud',
      image: 'assets/images/news_cloud.jpg',
      title: s.newsCloudTitle,
      source: s.newsCloudSource,
      date: s.newsCloudDate,
      body: s.newsCloudBody,
    ),
  ];
}

NewsArticle? findNews(S s, String id) {
  for (final article in sampleNews(s)) {
    if (article.id == id) return article;
  }
  return null;
}
