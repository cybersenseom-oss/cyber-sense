import 'package:cyber_sense/core/scan/threat_scan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('plain https site has no warning signs', () {
    final scan = ThreatScan.link('https://example.com');
    expect(scan.level, 'low');
    expect(scan.findings, isEmpty);
  });

  test('shortened brand lookalike is high risk', () {
    final scan = ThreatScan.link('http://paypal.secure-login.example/verify');
    expect(scan.findings, containsAll(['notHttps', 'suspiciousWords', 'brandMismatch']));
    expect(scan.level, 'high');
  });

  test('urgent email that asks for a password is flagged', () {
    final scan = ThreatScan.email('Urgent: verify your account now and send your password.');
    expect(scan.findings, containsAll(['emailUrgency', 'emailCredentials']));
    expect(scan.level, isNot('low'));
  });

  test('email with a risky link is flagged', () {
    final scan = ThreatScan.email('Please open http://bit.ly/account-update today.');
    expect(scan.findings, contains('emailLink'));
  });
}
