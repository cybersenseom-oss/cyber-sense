import 'package:cyber_sense/core/localization/generated/app_localizations.dart';
import 'package:cyber_sense/core/storage/token_store.dart';
import 'package:cyber_sense/data/mock/mock_store.dart';
import 'package:cyber_sense/data/models.dart';
import 'package:cyber_sense/features/auth/otp_screen.dart';
import 'package:cyber_sense/state/auth_controller.dart';
import 'package:cyber_sense/state/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('otp boxes accept six digits, paste, and backspace', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsController(prefs);
    await settings.setLocale(const Locale('en'));
    final memory = MemoryTokenStore();
    final store = MockStore(prefs);
    await store.load();
    final auth = AuthController(
      repository: MockAuthRepository(store),
      persistent: memory,
      memory: MemoryTokenStore(),
      active: ActiveTokenStore(memory),
      settings: settings,
    );
    auth.pendingChallenge = const OtpChallenge(
      id: 'c1',
      maskedPhone: '+968 •••• 4567',
      purpose: 'signup',
      expiresIn: 120,
      resendIn: 60,
      attemptsLeft: 5,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>.value(
        value: auth,
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: S.supportedLocales,
          localizationsDelegates: S.localizationsDelegates,
          home: const OtpScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('WhatsApp OTP Verification'), findsOneWidget);
    expect(find.text('We have sent a 6-digit code to your WhatsApp number.'), findsOneWidget);
    expect(find.text('Do not share your OTP with anyone. We will never ask you for it.'), findsOneWidget);
    expect(find.text('Verify'), findsOneWidget);
    expect(find.text("Didn't get the code?"), findsOneWidget);
    expect(find.text('Resend'), findsOneWidget);
    expect(find.text('Resend (60)'), findsNothing);
    expect(find.text('Change Number'), findsNothing);
    expect(find.text('Cyber Sense'), findsOneWidget);

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.maxLength, 6);
    expect(field.autofillHints, contains(AutofillHints.oneTimeCode));

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    for (final digit in ['1', '2', '3', '4', '5', '6']) {
      expect(find.text(digit), findsOneWidget);
    }

    await tester.enterText(find.byType(TextField), '12345');
    await tester.pump();
    expect(find.text('6'), findsNothing);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('Verify'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('otp layout fits a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsController(prefs);
    await settings.setLocale(const Locale('en'));
    final memory = MemoryTokenStore();
    final store = MockStore(prefs);
    await store.load();
    final auth = AuthController(
      repository: MockAuthRepository(store),
      persistent: memory,
      memory: MemoryTokenStore(),
      active: ActiveTokenStore(memory),
      settings: settings,
    );
    auth.pendingChallenge = const OtpChallenge(
      id: 'c1',
      maskedPhone: '+968 •••• 4567',
      purpose: 'signup',
      expiresIn: 40,
      resendIn: 0,
      attemptsLeft: 2,
      remainingResends: 1,
      lockoutSeconds: 400,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>.value(
        value: auth,
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: S.supportedLocales,
          localizationsDelegates: S.localizationsDelegates,
          home: const OtpScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('WhatsApp OTP Verification'), findsOneWidget);
    expect(find.text('Verify'), findsOneWidget);
    expect(find.text('2 attempts left'), findsOneWidget);
    expect(find.text('1 resends remaining'), findsOneWidget);
    expect(find.text('Verification is paused for 400s'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });
}
