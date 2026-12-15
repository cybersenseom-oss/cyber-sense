import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/network/api_client.dart';

class GmailController extends ChangeNotifier {
  GmailController(this._api);

  final ApiClient? _api;
  bool loading = false;
  String? error;
  Map<String, dynamic> status = {'connected': false, 'status': 'disconnected'};
  Map<String, dynamic> scans = {'summary': {'total': 0, 'SAFE': 0, 'SUSPICIOUS': 0, 'MALICIOUS': 0}, 'results': <dynamic>[]};

  bool get offline => _api == null;

  Future<void> refresh() async {
    if (_api == null) {
      error = 'offline';
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    notifyListeners();
    try {
      status = await _api.get('/gmail/status');
      if (status['connected'] == true) {
        scans = await _api.get('/gmail/scans');
      } else {
        scans = {'summary': {'total': 0, 'SAFE': 0, 'SUSPICIOUS': 0, 'MALICIOUS': 0}, 'results': <dynamic>[]};
      }
    } catch (_) {
      error = 'failed';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> connect({bool reconnect = false}) async {
    if (_api == null) {
      error = 'offline';
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _api.get('/gmail/connect', query: {'reconnect': reconnect});
      final url = '${result['authorization_url'] ?? ''}';
      final uri = Uri.tryParse(url);
      if (uri == null || uri.scheme != 'https' || uri.host != 'accounts.google.com') {
        error = 'failed';
      } else {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      error = 'failed';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> scan() async {
    if (_api == null) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _api.post('/gmail/scan', {'limit': 2});
      scans = await _api.get('/gmail/scans');
      status = await _api.get('/gmail/status');
    } catch (_) {
      error = 'failed';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> disconnect() async {
    if (_api == null) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _api.post('/gmail/disconnect', {});
      status = {'connected': false, 'status': 'disconnected'};
      scans = {'summary': {'total': 0, 'SAFE': 0, 'SUSPICIOUS': 0, 'MALICIOUS': 0}, 'results': <dynamic>[]};
    } catch (_) {
      error = 'failed';
    }
    loading = false;
    notifyListeners();
  }
}
