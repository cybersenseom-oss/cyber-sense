class ThreatScan {
  const ThreatScan({required this.level, required this.findings});

  final String level;
  final List<String> findings;

  static ThreatScan link(String input) {
    final text = input.trim();
    final uri = _uri(text);
    if (uri == null || uri.host.isEmpty) {
      return const ThreatScan(level: 'high', findings: ['invalidLink']);
    }
    final findings = _linkFindings(text, uri);
    return ThreatScan(level: _level(findings.length), findings: findings);
  }

  static ThreatScan email(String input) {
    final text = input.trim();
    final folded = text.toLowerCase();
    final findings = <String>[];
    if (_containsAny(folded, _urgency)) findings.add('emailUrgency');
    if (_containsAny(folded, _credentials)) findings.add('emailCredentials');
    if (_containsAny(folded, _threats)) findings.add('emailThreat');

    final links = _urlsIn(text);
    var riskyLink = false;
    for (final link in links) {
      final uri = _uri(link);
      if (uri == null) continue;
      final linkFindings = _linkFindings(link, uri);
      if (linkFindings.isNotEmpty) riskyLink = true;
    }
    if (riskyLink) findings.add('emailLink');
    return ThreatScan(level: _level(findings.length), findings: findings);
  }

  static List<String> _linkFindings(String raw, Uri uri) {
    final host = uri.host.toLowerCase();
    final haystack = '${uri.host}${uri.path}${uri.query}'.toLowerCase();
    final findings = <String>[];
    if (uri.scheme == 'http') findings.add('notHttps');
    if (_ip.hasMatch(host) || host.contains(':')) findings.add('ipHost');
    if (uri.userInfo.isNotEmpty) findings.add('userInfo');
    if (host.contains('xn--')) findings.add('punycode');
    if (raw.length > 180) findings.add('longUrl');
    if (host.split('.').where((part) => part.isNotEmpty).length > 4) findings.add('manySubdomains');
    if (_shorteners.contains(host)) findings.add('shortener');
    if (_containsAny(haystack, _suspiciousWords)) findings.add('suspiciousWords');
    if (_brandMismatch(host)) findings.add('brandMismatch');
    return findings;
  }

  static bool _brandMismatch(String host) {
    for (final entry in _brands.entries) {
      final mentioned = host.split('.').any((label) => label.contains(entry.key));
      if (!mentioned) continue;
      final official = entry.value.any((domain) => host == domain || host.endsWith('.$domain'));
      if (!official) return true;
    }
    return false;
  }

  static Uri? _uri(String input) {
    final text = input.trim();
    final withScheme = text.contains('://') ? text : 'https://$text';
    final uri = Uri.tryParse(withScheme);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    return uri;
  }

  static List<String> _urlsIn(String text) {
    return _urlPattern.allMatches(text).map((match) => match.group(0)!.replaceAll(RegExp(r'[),.;]+$'), '')).toList();
  }

  static bool _containsAny(String text, List<String> needles) {
    return needles.any(text.contains);
  }

  static String _level(int count) {
    if (count <= 0) return 'low';
    if (count <= 2) return 'caution';
    return 'high';
  }

  static final _ip = RegExp(r'^(?:\d{1,3}\.){3}\d{1,3}$');
  static final _urlPattern = RegExp(r'https?:\/\/[^\s<>"\]]+', caseSensitive: false);
  static const _shorteners = {'bit.ly', 'tinyurl.com', 't.co', 'goo.gl', 'ow.ly', 'is.gd', 'cutt.ly', 'rb.gy'};
  static const _suspiciousWords = ['login', 'verify', 'password', 'account', 'secure', 'update', 'wallet', 'confirm', 'bank'];
  static const _brands = {
    'paypal': ['paypal.com'],
    'apple': ['apple.com', 'icloud.com'],
    'google': ['google.com'],
    'microsoft': ['microsoft.com', 'live.com', 'office.com'],
    'amazon': ['amazon.com'],
    'whatsapp': ['whatsapp.com'],
    'netflix': ['netflix.com'],
  };
  static const _urgency = ['urgent', 'immediately', 'act now', 'suspended', 'verify your account', 'limited time', 'عاجل', 'فورا', 'تم ايقاف', 'تم إيقاف', 'تحقق من حساب'];
  static const _credentials = ['password', 'one-time', 'otp', 'cvv', 'pin code', 'كلمة المرور', 'رمز التحقق', 'رقم البطاقة'];
  static const _threats = ['account will be closed', 'legal action', 'سيتم إغلاق', 'إجراء قانوني', 'سيتم حظر'];
}
