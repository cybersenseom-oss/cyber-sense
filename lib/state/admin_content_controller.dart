import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';

class AdminContentController extends ChangeNotifier {
  AdminContentController(this._api);

  final ApiClient? _api;
  bool loading = false;
  String? error;
  List<Map<String, dynamic>> tips = [];
  List<Map<String, dynamic>> news = [];

  bool get offline => _api == null;

  Future<void> load({String language = 'en'}) async {
    if (_api == null) {
      error = 'offline';
      tips = [];
      news = [];
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    notifyListeners();
    try {
      final tipResult = await _api.get('/tips', query: {'language': language});
      final newsResult = await _api.get(
        '/security-news',
        query: {'source_type': 'admin', 'language': language, 'page': 1, 'limit': 50},
      );
      tips = _items(tipResult);
      news = _items(newsResult).where((row) => '${row['source_type'] ?? 'admin'}' == 'admin').toList();
      // Feed may still include mixed rows; prefer explicit admin filter when present.
      if (news.isEmpty) {
        news = _items(newsResult)
            .where((row) => row['source_type'] == null || '${row['source_type']}' == 'admin')
            .toList();
      }
    } on ApiException catch (e) {
      error = e.code;
      tips = [];
      news = [];
    } catch (_) {
      error = 'failed';
      tips = [];
      news = [];
    }
    loading = false;
    notifyListeners();
  }

  Future<void> createTip({required String title, required String body, required String language}) async {
    await _api!.post('/tips', {'title': title, 'body': body, 'language': language});
    await load(language: language);
  }

  Future<void> updateTip({
    required String id,
    required String title,
    required String body,
    required String language,
  }) async {
    await _api!.patch('/tips/$id', {'title': title, 'body': body, 'language': language});
    await load(language: language);
  }

  Future<void> deleteTip(String id, {required String language}) async {
    await _api!.delete('/tips/$id');
    await load(language: language);
  }

  Future<void> createNews({required String title, required String content}) async {
    await _api!.post('/security-news', {'title': title, 'content': content});
    await load();
  }

  Future<void> updateNews({required String id, required String title, required String content}) async {
    await _api!.patch('/security-news/$id', {'title': title, 'content': content});
    await load();
  }

  Future<void> deleteNews(String id) async {
    await _api!.delete('/security-news/$id');
    await load();
  }

  List<Map<String, dynamic>> _items(Map<String, dynamic> result) {
    final raw = result['items'];
    if (raw is! List) return [];
    return raw.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
  }
}
