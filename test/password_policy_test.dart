import 'package:cyber_sense/core/localization/generated/app_localizations.dart';
import 'package:cyber_sense/core/localization/generated/app_localizations_ar.dart';
import 'package:cyber_sense/core/localization/generated/app_localizations_en.dart';
import 'package:cyber_sense/core/utils/password_policy.dart';
import 'package:cyber_sense/core/utils/validators.dart';
import 'package:cyber_sense/core/widgets/cs_controls.dart';
import 'package:cyber_sense/core/widgets/password_rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const validNine = 'User#2026';
  const validSixteen = 'Abcdefg1#2345678';

  test('frontend rules match the backend password vectors', () {
    const cases = <String, bool>{
      validNine: true,
      validSixteen: true,
      'Admin#2026': true,
      'Demo#2026': true,
      'Abcdef1#': false,
      'Abcdefg1#23456789': false,
      'abcdef1#x': false,
      'ABCDEF1#X': false,
      'Abcdefg#x': false,
      'Abcdefg12': false,
      'Abcdefg1^': false,
      'Abcdef1# x': false,
      'Abcdef1#م': false,
      'Abcdef1#é': false,
    };
    for (final entry in cases.entries) {
      expect(PasswordPolicy.isValid(entry.key), entry.value, reason: 'length ${entry.key.length}');
    }
    expect(PasswordPolicy.lengthOk(validNine), isTrue);
    expect(PasswordPolicy.lengthOk(validSixteen), isTrue);
    expect(PasswordPolicy.lengthOk('Abcdef1#'), isFalse);
    expect(PasswordPolicy.lengthOk('Abcdefg1#23456789'), isFalse);
    expect(PasswordPolicy.upperOk('abcdef1#x'), isFalse);
    expect(PasswordPolicy.lowerOk('ABCDEF1#X'), isFalse);
    expect(PasswordPolicy.digitOk('Abcdefg#x'), isFalse);
    expect(PasswordPolicy.specialOk('Abcdefg12'), isFalse);
    expect(PasswordPolicy.specialOk('Abcdefg1^'), isFalse);
    expect(PasswordPolicy.specialOk('Abcdef1# x'), isFalse);
    expect(PasswordPolicy.specialOk('Abcdef1#م'), isFalse);
  });

  test('confirmation must match and login stays non-empty only', () {
    final english = AppValidators(SEn());
    expect(english.password(validNine), isNull);
    expect(english.password(validSixteen), isNull);
    expect(english.password('Abcdefg1^'), isNotNull);
    expect(english.confirmPassword('User#2027', validNine), SEn().validationPasswordMatch);
    expect(english.confirmPassword(validNine, validNine), isNull);
    expect(english.loginPassword('password'), isNull);
    expect(english.loginPassword(''), isNotNull);
    expect(SEn().passwordRuleLength, 'Between 9–16 characters');
    expect(SAr().passwordRuleLength, 'بين 9 و16 حرفًا');
    expect(SEn().passwordRuleSpecial, contains('~'));
    expect(SAr().passwordRuleSpecial, contains('~'));
  });

  testWidgets('requirement indicators update as the password changes', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_host(StatefulBuilder(
      builder: (context, setState) {
        return Column(
          children: [
            TextField(controller: controller, onChanged: (_) => setState(() {})),
            PasswordRules(password: controller.text),
          ],
        );
      },
    )));
    expect(find.byIcon(Icons.cancel), findsNWidgets(5));
    expect(find.byIcon(Icons.check_circle), findsNothing);
    for (final icon in tester.widgetList<Icon>(find.byIcon(Icons.cancel))) {
      expect(icon.color, const Color(0xFFD14343));
    }

    await tester.enterText(find.byType(TextField), validNine);
    await tester.pump();
    expect(find.byIcon(Icons.check_circle), findsNWidgets(5));
    for (final icon in tester.widgetList<Icon>(find.byIcon(Icons.check_circle))) {
      expect(icon.color, const Color(0xFF1FA971));
    }
    expect(find.text('Between 9–16 characters'), findsOneWidget);
  });

  testWidgets('arabic checklist uses the same five requirements', (tester) async {
    await tester.pumpWidget(_host(const PasswordRules(password: ''), locale: Locale('ar')));
    expect(find.text('بين 9 و16 حرفًا'), findsOneWidget);
    expect(find.text('حرف إنجليزي كبير (A-Z)'), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsNWidgets(5));
  });

  testWidgets('password is hidden until the eye button is used', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_host(PasswordField(controller: controller, label: 'Password')));
    expect(tester.widget<EditableText>(find.byType(EditableText)).obscureText, isTrue);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(tester.widget<EditableText>(find.byType(EditableText)).obscureText, isFalse);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();
    expect(tester.widget<EditableText>(find.byType(EditableText)).obscureText, isTrue);
  });
}

Widget _host(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: S.supportedLocales,
    localizationsDelegates: S.localizationsDelegates,
    home: Scaffold(body: child),
  );
}
