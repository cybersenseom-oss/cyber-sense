import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../features/news/intel_filters.dart';

class IntelController extends ChangeNotifier {
  IntelController(this._api);

  final ApiClient? _api;
  bool loading = false;
  String? error;
  Map<String, dynamic> stats = {};
  List<Map<String, dynamic>> articles = [];
  List<Map<String, dynamic>> vulnerabilities = [];
  int page = 1;
  int total = 0;
  int vulnPage = 1;
  int vulnTotal = 0;
  String chip = 'all';
  String query = '';
  String sort = 'newest';
  String vulnQuery = '';
  List<Map<String, dynamic>> securityItems = [];
  int securityTotal = 0;
  int securityPage = 1;
  String securityChip = 'all';
  String securitySearch = '';
  String securityLanguage = 'en';

  bool get offline => _api == null;

  Future<void> loadSecurity([String? language]) async {
    if (language == 'ar' || language == 'en') securityLanguage = language!;
    if (_api == null) {
      error = 'offline';
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _api.get('/security-news', query: securityQuery(chip: securityChip, search: securitySearch, page: securityPage, language: securityLanguage));
      securityItems = _items(result);
      securityTotal = _int(result['total']);
      securityPage = _int(result['page'], fallback: securityPage);
    } catch (_) {
      error = 'failed';
    }
    loading = false;
    notifyListeners();
  }

  Map<String, dynamic>? securityItem(String id) {
    for (final item in securityItems) {
      if ('${item['id']}' == id) return item;
    }
    return null;
  }

  Future<void> loadNews() async {
    if (_api == null) {
      error = 'offline';
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    notifyListeners();
    try {
      stats = await _api.get('/intelligence/statistics');
      final news = await _api.get('/news', query: newsQuery(chip: chip, query: query, page: page, sort: sort));
      articles = _items(news);
      total = _int(news['total']);
      page = _int(news['page'], fallback: page);
    } catch (_) {
      error = 'failed';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> loadVulnerabilities() async {
    if (_api == null) {
      error = 'offline';
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    notifyListeners();
    try {
      stats = await _api.get('/intelligence/statistics');
      final path = vulnQuery.trim().length >= 2 ? '/vulnerabilities/search' : '/vulnerabilities';
      final result = await _api.get(path, query: {'page': vulnPage, 'page_size': 20, if (vulnQuery.trim().length >= 2) 'q': vulnQuery.trim()});
      vulnerabilities = _items(result);
      vulnTotal = _int(result['total']);
      vulnPage = _int(result['page'], fallback: vulnPage);
    } catch (_) {
      error = 'failed';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> refreshNews() async {
    if (_api == null) return;
    try {
      await _api.post('/intelligence/sync', const {}, query: const {'source': 'rss'});
    } catch (_) {}
    await loadNews();
  }

  Future<Map<String, dynamic>?> article(String id) async {
    if (_api == null) return null;
    return _api.get('/news/$id');
  }

  Future<Map<String, dynamic>?> vulnerability(String cveId) async {
    if (_api == null) return null;
    return _api.get('/vulnerabilities/$cveId');
  }

  List<Map<String, dynamic>> _items(Map<String, dynamic> json) {
    final raw = json['items'];
    if (raw is! List) return [];
    return raw.whereType<Map>().map((item) => item.map((key, value) => MapEntry(key.toString(), value))).toList();
  }

  int _int(Object? value, {int fallback = 0}) => int.tryParse('$value') ?? fallback;
}
