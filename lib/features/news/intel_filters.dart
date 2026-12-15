Map<String, dynamic> newsQuery({required String chip, String query = '', int page = 1, String sort = 'newest'}) {
  final params = <String, dynamic>{'page': page, 'page_size': 20, 'sort': sort};
  final text = query.trim();
  if (text.length >= 2) params['q'] = text;
  switch (chip) {
    case 'cyber':
      params['group'] = 'cyber';
    case 'technology':
      params['group'] = 'technology';
    case 'ai':
      params['category'] = 'artificial_intelligence';
    case 'malware':
      params['category'] = 'malware';
    case 'ransomware':
      params['category'] = 'ransomware';
    case 'phishing':
      params['category'] = 'phishing';
    case 'vulnerabilities':
      params['category'] = 'vulnerabilities';
    case 'ar':
      params['language'] = 'ar';
    case 'en':
      params['language'] = 'en';
  }
  return params;
}

Map<String, dynamic> securityQuery({required String chip, String search = '', int page = 1, String language = 'en'}) {
  final params = <String, dynamic>{'source_type': 'all', 'page': page, 'limit': 20, 'sort': 'newest', 'language': language == 'ar' ? 'ar' : 'en'};
  final text = search.trim();
  if (text.length >= 2) params['search'] = text;
  switch (chip) {
    case 'admin':
      params['source_type'] = 'admin';
    case 'cyber':
      params['category'] = 'cyber';
    case 'technology':
      params['category'] = 'technology';
    case 'ai':
      params['category'] = 'artificial_intelligence';
    case 'vulnerabilities':
      params['category'] = 'vulnerabilities';
  }
  return params;
}

int pageCount(int total, int pageSize) {
  if (total <= 0 || pageSize <= 0) return 1;
  return (total + pageSize - 1) ~/ pageSize;
}
