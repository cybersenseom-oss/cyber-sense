import 'package:cyber_sense/features/news/intel_filters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('news filters map to the server query', () {
    expect(newsQuery(chip: 'all'), {'page': 1, 'page_size': 20, 'sort': 'newest'});
    expect(newsQuery(chip: 'ransomware', query: ' hospital '), {'page': 1, 'page_size': 20, 'sort': 'newest', 'q': 'hospital', 'category': 'ransomware'});
    expect(newsQuery(chip: 'ar', page: 2), {'page': 2, 'page_size': 20, 'sort': 'newest', 'language': 'ar'});
    expect(newsQuery(chip: 'cyber', sort: 'oldest')['group'], 'cyber');
    expect(newsQuery(chip: 'ai')['category'], 'artificial_intelligence');
    expect(newsQuery(chip: 'all', query: 'a').containsKey('q'), isFalse);
    expect(securityQuery(chip: 'admin', language: 'ar'), {'source_type': 'admin', 'page': 1, 'limit': 20, 'sort': 'newest', 'language': 'ar'});
    expect(securityQuery(chip: 'all', language: 'en', search: ' تنبيه '), {'source_type': 'all', 'page': 1, 'limit': 20, 'sort': 'newest', 'language': 'en', 'search': 'تنبيه'});
    expect(securityQuery(chip: 'cyber')['language'], 'en');
  });

  test('pagination count covers partial last pages', () {
    expect(pageCount(0, 20), 1);
    expect(pageCount(20, 20), 1);
    expect(pageCount(21, 20), 2);
  });
}
