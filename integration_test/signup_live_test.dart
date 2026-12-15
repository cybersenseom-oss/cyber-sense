import 'package:cyber_sense/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('create account reaches live API', (tester) async {
    await app.main();
    await tester.pump(const Duration(milliseconds: 2800));
    await tester.pumpAndSettle();

    if (find.text('Skip').evaluate().isNotEmpty) {
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Create Account'), findsWidgets);
    await tester.tap(find.text('Create Account').last);
    await tester.pumpAndSettle();

    final stamp = DateTime.now().millisecondsSinceEpoch.toString();
    final phone = '7111${stamp.substring(stamp.length - 4)}';
    final email = 'cstest${stamp.substring(stamp.length - 8)}';

    Future<void> fill(Key key, String value) async {
      final field = find.byKey(key);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pump();
    }

    await fill(const Key('signup_first_name'), 'Test');
    await fill(const Key('signup_last_name'), 'User');
    await fill(const Key('signup_email'), email);
    await fill(const Key('signup_phone'), phone);
    await fill(const Key('signup_password'), 'TestUser#23');
    await fill(const Key('signup_confirm'), 'TestUser#23');

    final submit = find.text('Create account');
    await tester.ensureVisible(submit);
    await tester.tap(submit);

    var sawOtp = false;
    var sawSendFailed = false;
    var sawUnexpected = false;
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 400));
      if (find.text('WhatsApp OTP Verification').evaluate().isNotEmpty) {
        sawOtp = true;
        break;
      }
      if (find.text('The code could not be sent. Try again.').evaluate().isNotEmpty) {
        sawSendFailed = true;
        break;
      }
      if (find.text('Something unexpected happened').evaluate().isNotEmpty) {
        sawUnexpected = true;
        break;
      }
    }

    expect(sawUnexpected, isFalse, reason: 'signup still mapped to unknownError');
    expect(sawOtp || sawSendFailed, isTrue, reason: 'signup did not reach OTP or a mapped API error');
  });
}
