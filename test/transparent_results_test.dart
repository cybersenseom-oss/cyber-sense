import 'package:cyber_sense/core/scan/transparent_results.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('groups providers into threat, domain, and AI sections', () {
    final rows = [
      {'name': 'virustotal', 'status': 'malicious'},
      {'name': 'safe_browsing', 'status': 'no_detection'},
      {'name': 'whois', 'status': 'ok'},
      {'name': 'qwen', 'status': 'ok', 'explanation': 'urgent'},
      {'name': 'page', 'status': 'opened'},
    ];
    expect(threatIntelProviders(rows).map((item) => item['name']), ['virustotal', 'safe_browsing']);
    expect(domainProviders(rows).single['name'], 'whois');
    expect(aiProviders(rows).single['explanation'], 'urgent');
    expect(otherProviders(rows).single['name'], 'page');
  });

  test('failed providers are never treated as successful safe hits', () {
    expect(providerLooksSuccessfulSafe({'name': 'virustotal', 'status': 'error'}), isFalse);
    expect(providerLooksSuccessfulSafe({'name': 'safe_browsing', 'status': 'unavailable'}), isFalse);
    expect(providerLooksSuccessfulSafe({'name': 'safe_browsing', 'status': 'no_detection'}), isTrue);
  });

  test('analysis status reflects incomplete evidence', () {
    expect(
      analysisStatusOf([
        {'name': 'virustotal', 'status': 'error'},
        {'name': 'safe_browsing', 'status': 'no_detection'},
      ]),
      AnalysisStatus.partial,
    );
    expect(
      analysisStatusOf([
        {'name': 'virustotal', 'status': 'unavailable'},
        {'name': 'safe_browsing', 'status': 'error'},
      ]),
      AnalysisStatus.failed,
    );
  });
}
