import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/api_client.dart';
import '../core/scan/threat_scan.dart';
import 'auth_controller.dart';

class ScanRecord {
  const ScanRecord({
    required this.id,
    required this.userId,
    required this.kind,
    required this.preview,
    required this.level,
    required this.findings,
    required this.createdAt,
    this.summary = '',
    this.providers = const [],
    this.riskScore,
    this.confidence = '',
  });

  final String id;
  final String userId;
  final String kind;
  final String preview;
  final String level;
  final List<String> findings;
  final DateTime createdAt;
  final String summary;
  final List<Map<String, String>> providers;
  final int? riskScore;
  final String confidence;

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'kind': kind,
        'preview': preview,
        'level': level,
        'findings': findings,
        'createdAt': createdAt.toIso8601String(),
        'summary': summary,
        'providers': providers,
        'riskScore': riskScore,
        'confidence': confidence,
      };

  factory ScanRecord.fromJson(Map<String, dynamic> json) {
    return ScanRecord(
      id: json['id'].toString(),
      userId: (json['userId'] ?? json['user_id'] ?? '').toString(),
      kind: json['kind'] as String,
      preview: json['preview'] as String,
      level: json['level'] as String,
      findings: (json['findings'] as List).map((item) => item.toString()).toList(),
      createdAt: DateTime.parse((json['createdAt'] ?? json['created_at']) as String),
      summary: (json['summary'] as String?) ?? '',
      riskScore: _readScore(json),
      confidence: (json['confidence'] as String?) ?? '',
      providers: ((json['providers'] as List?) ?? const [])
          .whereType<Map>()
          .map((item) => item.map((key, value) => MapEntry(key.toString(), value.toString())))
          .toList(),
    );
  }
}

int? _readScore(Map<String, dynamic> json) {
  final key = json.containsKey('riskScore') ? 'riskScore' : json.containsKey('risk_score') ? 'risk_score' : null;
  if (key == null || json[key] == null) return null;
  return int.tryParse('${json[key]}');
}

class ScanController extends ChangeNotifier {
  final SharedPreferences _prefs;
  final AuthController _auth;
  final ApiClient? _api;
  static const _key = 'security_scans_v1';
  static const _blockKey = 'cs_blocked_hosts_v1';

  List<ScanRecord> records = [];
  Set<String> blockedHosts = {};

  ScanController(this._prefs, this._auth, {ApiClient? api}) : _api = api {
    blockedHosts = _readBlocked();
  }

  bool isBlocked(String host) => blockedHosts.contains(host.toLowerCase());

  Future<void> setBlocked(String host, bool blocked) async {
    final name = host.toLowerCase();
    if (blocked) {
      blockedHosts.add(name);
    } else {
      blockedHosts.remove(name);
    }
    await _prefs.setStringList(_blockKey, blockedHosts.toList());
    notifyListeners();
  }

  int get linkCount => records.where((item) => item.kind == 'link').length;
  int get emailCount => records.where((item) => item.kind == 'email').length;
  int get highCount => records.where((item) => item.level == 'high').length;

  Future<void> load() async {
    if (_api != null && _auth.isAuthenticated) {
      try {
        final json = await _api.get('/scans');
        final items = (json['items'] as List?) ?? const [];
        records = items.whereType<Map>().map((item) => ScanRecord.fromJson(Map<String, dynamic>.from(item))).toList();
        notifyListeners();
        return;
      } catch (_) {}
    }
    records = _read().where((item) => item.userId == _auth.user?.id).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
  }

  Future<ScanRecord> checkLink(String input) => _check('link', input);

  Future<ScanRecord> checkEmail(String input) => _check('email', input);

  Future<ScanRecord> _check(String kind, String input) async {
    if (_api != null && _auth.isAuthenticated) {
      final json = await _api.post('/scans/$kind', {'content': input, 'share_with_providers': false});
      final record = ScanRecord.fromJson(json);
      records = [record, ...records.where((item) => item.id != record.id)];
      notifyListeners();
      return record;
    }
    return _save(kind, input, kind == 'link' ? ThreatScan.link(input) : ThreatScan.email(input));
  }

  Future<ScanRecord> _save(String kind, String input, ThreatScan scan) async {
    final userId = _auth.user?.id ?? 'local';
    final preview = input.trim().replaceAll(RegExp(r'\s+'), ' ');
    final record = ScanRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      userId: userId,
      kind: kind,
      preview: preview.length > 160 ? '${preview.substring(0, 160)}…' : preview,
      level: scan.level,
      findings: scan.findings,
      createdAt: DateTime.now(),
    );
    final all = _read()..insert(0, record);
    final kept = all.length > 40 ? all.sublist(0, 40) : all;
    await _prefs.setString(_key, jsonEncode(kept.map((item) => item.toJson()).toList()));
    records = kept.where((item) => item.userId == userId).toList();
    notifyListeners();
    return record;
  }

  Set<String> _readBlocked() => (_prefs.getStringList(_blockKey) ?? const []).map((item) => item.toLowerCase()).toSet();

  List<ScanRecord> _read() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded.whereType<Map>().map((item) => ScanRecord.fromJson(Map<String, dynamic>.from(item))).toList();
  }
}
