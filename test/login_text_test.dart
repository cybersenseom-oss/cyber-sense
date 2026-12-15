import 'package:cyber_sense/app.dart';
import 'package:cyber_sense/core/storage/token_store.dart';
import 'package:cyber_sense/data/mock/mock_store.dart';
import 'package:cyber_sense/state/account_controller.dart';
import 'package:cyber_sense/state/auth_controller.dart';
import 'package:cyber_sense/state/admin_content_controller.dart';
import 'package:cyber_sense/state/gmail_controller.dart';
import 'package:cyber_sense/state/intel_controller.dart';
import 'package:cyber_sense/state/scan_controller.dart';
import 'package:cyber_sense/state/settings_controller.dart';
import 'package:cyber_sense/state/tips_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({'onboarding_done': true, 'locale_code': 'en'});
    MockStore.latency = Duration.zero;
  });

  testWidgets('login screen text matches the reference copy and sizes', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsController(prefs);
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
    await auth.restore();
    final account = AccountController(repository: MockAccountRepository(store), auth: auth);
    final scans = ScanController(prefs, auth);
    await tester.pumpWidget(
      CyberSenseApp(
        settings: settings,
        auth: auth,
        account: account,
        scans: scans,
        intel: IntelController(null),
        tips: TipsController(null),
        adminContent: AdminContentController(null),
        gmail: GmailController(null),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Cyber Sense'), findsWidgets);
    expect(find.text('Welcome to Cyber Sense'), findsOneWidget);
    expect(find.text('Sign in to scan suspicious links\nand phishing emails.'), findsNothing);
    expect(find.text('Remember me'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('OR'), findsNothing);
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Google sign-in is not configured in this app.'), findsNothing);
    expect(find.text('Not registered yet?'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
    expect(find.text('أو'), findsNothing);

    Text textOf(String value) => tester.widget<Text>(find.text(value));

    final heading = textOf('Welcome to Cyber Sense');
    expect(heading.textAlign, TextAlign.start);
    expect(heading.style?.fontSize, 28);
    expect(heading.style?.fontWeight, FontWeight.w700);
    expect(heading.style?.color, const Color(0xFF0B1F33));

    final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields, hasLength(2));
    // Email matches Create Account: floating label + fixed domain suffix.
    expect(fields[0].decoration?.labelText, 'Email address');
    expect(fields[0].decoration?.suffixText, '@gmail.com');
    expect(fields[1].decoration?.hintText, 'Password');
    expect(fields[1].textAlign, TextAlign.start);
    expect(fields[1].decoration?.hintStyle?.fontSize, 17);
    expect(fields[1].decoration?.hintStyle?.fontWeight, FontWeight.w400);
    expect(fields[1].decoration?.hintStyle?.color, const Color(0xFF7B8995));

    final remember = textOf('Remember me');
    expect(remember.textAlign, TextAlign.start);
    expect(remember.style?.fontSize, 16);
    expect(remember.maxLines, 1);

    final forgot = textOf('Forgot password?');
    expect(forgot.textAlign, TextAlign.end);
    expect(forgot.style?.fontSize, 16);
    expect(forgot.style?.color, const Color(0xFF159F9F));

    final signIn = textOf('Sign in');
    expect(signIn.textAlign, TextAlign.center);
    expect(signIn.style?.fontSize, 20);
    expect(signIn.style?.fontWeight, FontWeight.w600);
    expect(signIn.style?.color, Colors.white);
    expect(signIn.maxLines, 1);

    final footer = textOf('Not registered yet?');
    expect(footer.textAlign, TextAlign.center);
    expect(footer.style?.fontSize, 17);
    expect(footer.style?.fontWeight, FontWeight.w400);

    final create = textOf('Sign up');
    expect(create.textAlign, TextAlign.center);
    expect(create.style?.fontSize, 17);
    expect(create.style?.fontWeight, FontWeight.w600);
    expect(create.style?.color, const Color(0xFF159F9F));

    await tester.enterText(find.byType(TextField).at(0), 'userمرحبا@mail.com');
    await tester.enterText(find.byType(TextField).at(1), 'Secretمرحبا#1');
    await tester.pump();
    // Login email is local-part only; @gmail.com is a fixed suffix.
    expect(tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text, 'usermail.com');
    expect(tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text, 'Secret#1');

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Aliعلي');
    await tester.enterText(find.byType(TextField).at(1), 'Smithبلوشي');
    await tester.enterText(find.byType(TextField).at(2), 'ruqaiyaاسم');
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text, 'Ali');
    expect(tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text, 'Smith');
    expect(tester.widget<TextField>(find.byType(TextField).at(2)).controller!.text, 'ruqaiya');

    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(320, 640);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
