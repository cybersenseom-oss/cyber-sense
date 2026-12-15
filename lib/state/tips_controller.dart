import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';

class TipsController extends ChangeNotifier {
  TipsController(this._api);

  final ApiClient? _api;
  bool loading = false;
  String? error;
  String language = 'en';
  List<Map<String, dynamic>> items = [];

  bool get offline => _api == null;

  Future<void> load([String? languageCode]) async {
    if (languageCode == 'ar' || languageCode == 'en') {
      language = languageCode!;
    }
    if (_api == null) {
      error = 'offline';
      items = [];
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _api.get('/tips', query: {'language': language});
      final raw = result['items'];
      items = raw is List
          ? raw.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList()
          : <Map<String, dynamic>>[];
    } catch (_) {
      error = 'failed';
      items = [];
    }
    loading = false;
    notifyListeners();
  }

  Map<String, dynamic>? tip(String id) {
    for (final item in items) {
      if ('${item['id']}' == id) return item;
    }
    return null;
  }
}
