import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of S
/// returned by `S.of(context)`.
///
/// Applications need to include `S.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: S.localizationsDelegates,
///   supportedLocales: S.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the S.supportedLocales
/// property.
abstract class S {
  S(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static S of(BuildContext context) {
    return Localizations.of<S>(context, S)!;
  }

  static const LocalizationsDelegate<S> delegate = _SDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Cyber Sense'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Think Before You Click'**
  String get appTagline;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'Security, with a clear identity'**
  String get onboardingTitle1;

  /// No description provided for @onboardingDesc1.
  ///
  /// In en, this message translates to:
  /// **'Cyber Sense is your home for cybersecurity. A focused place to protect access to your digital life.'**
  String get onboardingDesc1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'Accounts you can trust'**
  String get onboardingTitle2;

  /// No description provided for @onboardingDesc2.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your email, then confirm with a WhatsApp code. Sessions stay under your control.'**
  String get onboardingDesc2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In en, this message translates to:
  /// **'Ready for what comes next'**
  String get onboardingTitle3;

  /// No description provided for @onboardingDesc3.
  ///
  /// In en, this message translates to:
  /// **'User and admin access are already in place, so future security tools can be added without rebuilding the app.'**
  String get onboardingDesc3;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Cyber Sense'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Secure accounts, clear roles, and a foundation ready to grow.'**
  String get welcomeSubtitle;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @firstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get firstName;

  /// No description provided for @lastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get lastName;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumber;

  /// No description provided for @rememberMe.
  ///
  /// In en, this message translates to:
  /// **'Remember me'**
  String get rememberMe;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get loginButton;

  /// No description provided for @signUpButton.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get signUpButton;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @dontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Not registered yet?'**
  String get dontHaveAccount;

  /// No description provided for @signInHere.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInHere;

  /// No description provided for @signUpHere.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get signUpHere;

  /// No description provided for @loginHeading.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Cyber Sense'**
  String get loginHeading;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to scan suspicious links\nand phishing emails.'**
  String get loginSubtitle;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @createAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us who you are. We will verify the WhatsApp number before opening the account.'**
  String get createAccountSubtitle;

  /// No description provided for @whatsappOtpNote.
  ///
  /// In en, this message translates to:
  /// **'A 6-digit code will be sent to this WhatsApp number.'**
  String get whatsappOtpNote;

  /// No description provided for @passwordRules.
  ///
  /// In en, this message translates to:
  /// **'Use 9 to 16 characters, with upper and lower case, a number, and an allowed symbol.'**
  String get passwordRules;

  /// No description provided for @passwordRuleLength.
  ///
  /// In en, this message translates to:
  /// **'Between 9–16 characters'**
  String get passwordRuleLength;

  /// No description provided for @passwordRuleUpper.
  ///
  /// In en, this message translates to:
  /// **'Uppercase characters (A-Z)'**
  String get passwordRuleUpper;

  /// No description provided for @passwordRuleLower.
  ///
  /// In en, this message translates to:
  /// **'Lowercase characters (a-z)'**
  String get passwordRuleLower;

  /// No description provided for @passwordRuleNumber.
  ///
  /// In en, this message translates to:
  /// **'Numbers (0-9)'**
  String get passwordRuleNumber;

  /// No description provided for @passwordRuleSpecial.
  ///
  /// In en, this message translates to:
  /// **'Allowed special characters (~ * ! @ # \$ % _ + ? . : ; and curly braces)'**
  String get passwordRuleSpecial;

  /// No description provided for @passwordWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get passwordWeak;

  /// No description provided for @passwordMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get passwordMedium;

  /// No description provided for @passwordStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get passwordStrong;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// No description provided for @searchCountry.
  ///
  /// In en, this message translates to:
  /// **'Search country'**
  String get searchCountry;

  /// No description provided for @otpVerification.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get otpVerification;

  /// No description provided for @otpSentTo.
  ///
  /// In en, this message translates to:
  /// **'We sent a verification code to your WhatsApp'**
  String get otpSentTo;

  /// No description provided for @otpSentToNumber.
  ///
  /// In en, this message translates to:
  /// **'Code sent to {phoneNumber}'**
  String otpSentToNumber(String phoneNumber);

  /// No description provided for @enterOtp.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get enterOtp;

  /// No description provided for @verifyOtp.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyOtp;

  /// No description provided for @resendOtp.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendOtp;

  /// No description provided for @resendOtpIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds}s'**
  String resendOtpIn(int seconds);

  /// No description provided for @otpVerified.
  ///
  /// In en, this message translates to:
  /// **'Verification successful'**
  String get otpVerified;

  /// No description provided for @otpFailed.
  ///
  /// In en, this message translates to:
  /// **'That code is not correct'**
  String get otpFailed;

  /// No description provided for @otpExpired.
  ///
  /// In en, this message translates to:
  /// **'This code has expired'**
  String get otpExpired;

  /// No description provided for @resetStepExpired.
  ///
  /// In en, this message translates to:
  /// **'This reset step has expired. Request a new code.'**
  String get resetStepExpired;

  /// No description provided for @resetAlreadyUsed.
  ///
  /// In en, this message translates to:
  /// **'This password was already updated. Sign in with the new password.'**
  String get resetAlreadyUsed;

  /// No description provided for @otpExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'Code expires in {seconds}s'**
  String otpExpiresIn(int seconds);

  /// No description provided for @otpLockoutLeft.
  ///
  /// In en, this message translates to:
  /// **'Verification is paused for {seconds}s'**
  String otpLockoutLeft(int seconds);

  /// No description provided for @otpResendsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} resends remaining'**
  String otpResendsLeft(int count);

  /// No description provided for @otpResendLimit.
  ///
  /// In en, this message translates to:
  /// **'Resend limit reached. Try again later.'**
  String get otpResendLimit;

  /// No description provided for @didntGetCode.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get the code?'**
  String get didntGetCode;

  /// No description provided for @otpWhatsappTitle.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp OTP Verification'**
  String get otpWhatsappTitle;

  /// No description provided for @otpWhatsappBody.
  ///
  /// In en, this message translates to:
  /// **'We have sent a 6-digit code to your WhatsApp number.'**
  String get otpWhatsappBody;

  /// No description provided for @resendShort.
  ///
  /// In en, this message translates to:
  /// **'Resend'**
  String get resendShort;

  /// No description provided for @changeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change Number'**
  String get changeNumber;

  /// No description provided for @attemptsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} attempts left'**
  String attemptsLeft(int count);

  /// No description provided for @devOtpHint.
  ///
  /// In en, this message translates to:
  /// **'Development code: {code}'**
  String devOtpHint(String code);

  /// No description provided for @otpDoNotShare.
  ///
  /// In en, this message translates to:
  /// **'Do not share your OTP with anyone. We will never ask you for it.'**
  String get otpDoNotShare;

  /// No description provided for @codeResent.
  ///
  /// In en, this message translates to:
  /// **'A new code has been sent'**
  String get codeResent;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordDesc.
  ///
  /// In en, this message translates to:
  /// **'Enter the WhatsApp number on your account. We will send a reset code.'**
  String get forgotPasswordDesc;

  /// No description provided for @sendResetCode.
  ///
  /// In en, this message translates to:
  /// **'Send reset code'**
  String get sendResetCode;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmNewPassword;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @passwordResetSuccess.
  ///
  /// In en, this message translates to:
  /// **'Password updated. You can sign in now.'**
  String get passwordResetSuccess;

  /// No description provided for @createNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get createNewPassword;

  /// No description provided for @backToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to login'**
  String get backToLogin;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity;

  /// No description provided for @usersShort.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get usersShort;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @welcomeBackUser.
  ///
  /// In en, this message translates to:
  /// **'Welcome back, {name}'**
  String welcomeBackUser(String name);

  /// No description provided for @userSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Check a suspicious link or email before you act on it.'**
  String get userSubtitle;

  /// No description provided for @adminSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Workspace overview for accounts and access.'**
  String get adminSubtitle;

  /// No description provided for @adminWelcomeLine.
  ///
  /// In en, this message translates to:
  /// **'Welcome back,'**
  String get adminWelcomeLine;

  /// No description provided for @adminManageHint.
  ///
  /// In en, this message translates to:
  /// **'Create and manage security news and tips for users.'**
  String get adminManageHint;

  /// No description provided for @adminStatTotalBody.
  ///
  /// In en, this message translates to:
  /// **'All registered users in Cyber Sense.'**
  String get adminStatTotalBody;

  /// No description provided for @adminStatActiveBody.
  ///
  /// In en, this message translates to:
  /// **'Active accounts that can access the system.'**
  String get adminStatActiveBody;

  /// No description provided for @adminStatBannedBody.
  ///
  /// In en, this message translates to:
  /// **'Blocked accounts due to policy violations.'**
  String get adminStatBannedBody;

  /// No description provided for @adminStatInactiveBody.
  ///
  /// In en, this message translates to:
  /// **'Accounts that are currently inactive.'**
  String get adminStatInactiveBody;

  /// No description provided for @adminContentTitle.
  ///
  /// In en, this message translates to:
  /// **'News & tips'**
  String get adminContentTitle;

  /// No description provided for @adminContentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Publish security tips and administrator news for the app.'**
  String get adminContentSubtitle;

  /// No description provided for @adminContentOpen.
  ///
  /// In en, this message translates to:
  /// **'Manage news & tips'**
  String get adminContentOpen;

  /// No description provided for @adminContentTipsTab.
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get adminContentTipsTab;

  /// No description provided for @adminContentNewsTab.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get adminContentNewsTab;

  /// No description provided for @adminContentAddTip.
  ///
  /// In en, this message translates to:
  /// **'Add tip'**
  String get adminContentAddTip;

  /// No description provided for @adminContentEditTip.
  ///
  /// In en, this message translates to:
  /// **'Edit tip'**
  String get adminContentEditTip;

  /// No description provided for @adminContentAddNews.
  ///
  /// In en, this message translates to:
  /// **'Add news'**
  String get adminContentAddNews;

  /// No description provided for @adminContentEditNews.
  ///
  /// In en, this message translates to:
  /// **'Edit news'**
  String get adminContentEditNews;

  /// No description provided for @adminContentDeleteTip.
  ///
  /// In en, this message translates to:
  /// **'Delete this tip?'**
  String get adminContentDeleteTip;

  /// No description provided for @adminContentDeleteNews.
  ///
  /// In en, this message translates to:
  /// **'Delete this news item?'**
  String get adminContentDeleteNews;

  /// No description provided for @adminContentDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get adminContentDeleteAction;

  /// No description provided for @adminContentDefaultTip.
  ///
  /// In en, this message translates to:
  /// **'This default tip is shown until you publish your own. Use Add or Edit to publish one you can delete.'**
  String get adminContentDefaultTip;

  /// No description provided for @adminContentTitleField.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get adminContentTitleField;

  /// No description provided for @adminContentBodyField.
  ///
  /// In en, this message translates to:
  /// **'Body'**
  String get adminContentBodyField;

  /// No description provided for @adminContentLanguageField.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get adminContentLanguageField;

  /// No description provided for @adminContentSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get adminContentSaved;

  /// No description provided for @adminContentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted.'**
  String get adminContentDeleted;

  /// No description provided for @totalUsers.
  ///
  /// In en, this message translates to:
  /// **'Total accounts'**
  String get totalUsers;

  /// No description provided for @activeUsers.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeUsers;

  /// No description provided for @bannedUsers.
  ///
  /// In en, this message translates to:
  /// **'Banned'**
  String get bannedUsers;

  /// No description provided for @inactiveUsers.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactiveUsers;

  /// No description provided for @recentUsers.
  ///
  /// In en, this message translates to:
  /// **'Recent accounts'**
  String get recentUsers;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @upcomingTools.
  ///
  /// In en, this message translates to:
  /// **'Security tools'**
  String get upcomingTools;

  /// No description provided for @upcomingToolsBody.
  ///
  /// In en, this message translates to:
  /// **'These checks stay on this device. They look for warning signs and do not open the link.'**
  String get upcomingToolsBody;

  /// No description provided for @threatAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Threat analysis'**
  String get threatAnalysis;

  /// No description provided for @emailScanner.
  ///
  /// In en, this message translates to:
  /// **'Email scanner'**
  String get emailScanner;

  /// No description provided for @urlChecker.
  ///
  /// In en, this message translates to:
  /// **'Link checker'**
  String get urlChecker;

  /// No description provided for @securityReports.
  ///
  /// In en, this message translates to:
  /// **'Security reports'**
  String get securityReports;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get comingSoon;

  /// No description provided for @featureComingSoon.
  ///
  /// In en, this message translates to:
  /// **'This area is reserved for a future release.'**
  String get featureComingSoon;

  /// No description provided for @scanLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a web address'**
  String get scanLinkHint;

  /// No description provided for @scanEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the message text'**
  String get scanEmailHint;

  /// No description provided for @scanThreatHint.
  ///
  /// In en, this message translates to:
  /// **'A summary of checks on this device'**
  String get scanThreatHint;

  /// No description provided for @scanReportsHint.
  ///
  /// In en, this message translates to:
  /// **'Results you saved on this device'**
  String get scanReportsHint;

  /// No description provided for @scanLinkField.
  ///
  /// In en, this message translates to:
  /// **'https://example.com'**
  String get scanLinkField;

  /// No description provided for @scanEmailField.
  ///
  /// In en, this message translates to:
  /// **'Enter an email address...'**
  String get scanEmailField;

  /// No description provided for @scanAction.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get scanAction;

  /// No description provided for @scanDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This checks for warning signs. A link check opens the page. It does not prove a message is safe.'**
  String get scanDisclaimer;

  /// No description provided for @scanLinkDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'A link check opens the page and reviews the response, then sends the address to VirusTotal and Google Safe Browsing and the domain name to WHOIS. A clear result is not a guarantee.'**
  String get scanLinkDisclaimer;

  /// No description provided for @scanCheckedLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get scanCheckedLinks;

  /// No description provided for @scanCheckedEmails.
  ///
  /// In en, this message translates to:
  /// **'Emails'**
  String get scanCheckedEmails;

  /// No description provided for @scanHighRisk.
  ///
  /// In en, this message translates to:
  /// **'High risk'**
  String get scanHighRisk;

  /// No description provided for @scanNoReports.
  ///
  /// In en, this message translates to:
  /// **'No checks yet. Start with a link or an email.'**
  String get scanNoReports;

  /// No description provided for @scanLevelLow.
  ///
  /// In en, this message translates to:
  /// **'Low risk'**
  String get scanLevelLow;

  /// No description provided for @scanLevelCaution.
  ///
  /// In en, this message translates to:
  /// **'Be careful'**
  String get scanLevelCaution;

  /// No description provided for @scanLevelHigh.
  ///
  /// In en, this message translates to:
  /// **'High risk'**
  String get scanLevelHigh;

  /// No description provided for @scanLevelLowBody.
  ///
  /// In en, this message translates to:
  /// **'No common warning signs were found.'**
  String get scanLevelLowBody;

  /// No description provided for @scanLevelCautionBody.
  ///
  /// In en, this message translates to:
  /// **'A few warning signs were found. Do not enter passwords or codes.'**
  String get scanLevelCautionBody;

  /// No description provided for @scanLevelHighBody.
  ///
  /// In en, this message translates to:
  /// **'Several warning signs were found. Do not open it or reply.'**
  String get scanLevelHighBody;

  /// No description provided for @scanLevelUnknownBody.
  ///
  /// In en, this message translates to:
  /// **'No local warning signs were found, and no outside check confirmed this. That does not mean it is safe.'**
  String get scanLevelUnknownBody;

  /// No description provided for @scanVerdictSafe.
  ///
  /// In en, this message translates to:
  /// **'Safe'**
  String get scanVerdictSafe;

  /// No description provided for @scanVerdictCaution.
  ///
  /// In en, this message translates to:
  /// **'Suspicious'**
  String get scanVerdictCaution;

  /// No description provided for @scanVerdictDanger.
  ///
  /// In en, this message translates to:
  /// **'Phishing'**
  String get scanVerdictDanger;

  /// No description provided for @scanVerdictUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get scanVerdictUnknown;

  /// No description provided for @scanVerdictBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked — Private/Internal Address'**
  String get scanVerdictBlocked;

  /// No description provided for @scanVerdictBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'This request was blocked by SSRF protection because the address is private or internal. It was not confirmed as phishing.'**
  String get scanVerdictBlockedBody;

  /// No description provided for @scanAnalysisBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked before scanning. The address was not sent to threat intelligence.'**
  String get scanAnalysisBlocked;

  /// No description provided for @scanAdviceBlocked.
  ///
  /// In en, this message translates to:
  /// **'Do not open this address. This result is a security block, not a phishing detection.'**
  String get scanAdviceBlocked;

  /// No description provided for @scanVerdictSafeBody.
  ///
  /// In en, this message translates to:
  /// **'No known threat was found. This is not a guarantee.'**
  String get scanVerdictSafeBody;

  /// No description provided for @scanVerdictCautionBody.
  ///
  /// In en, this message translates to:
  /// **'Some warning signs were found. Do not enter passwords or codes.'**
  String get scanVerdictCautionBody;

  /// No description provided for @scanVerdictDangerBody.
  ///
  /// In en, this message translates to:
  /// **'This looks dangerous. Do not open it or reply.'**
  String get scanVerdictDangerBody;

  /// No description provided for @scanVerdictUnknownBody.
  ///
  /// In en, this message translates to:
  /// **'This check did not reach a clear result. That does not mean it is safe.'**
  String get scanVerdictUnknownBody;

  /// No description provided for @scanScoreValue.
  ///
  /// In en, this message translates to:
  /// **'Risk score {score} / 100'**
  String scanScoreValue(Object score);

  /// No description provided for @scanScoreHint.
  ///
  /// In en, this message translates to:
  /// **'A lower score means lower risk. 0–24 is Safe, 25–59 is Suspicious, and 60–100 is Phishing.'**
  String get scanScoreHint;

  /// No description provided for @scanSectionThreatIntel.
  ///
  /// In en, this message translates to:
  /// **'Threat intelligence'**
  String get scanSectionThreatIntel;

  /// No description provided for @scanSectionDomain.
  ///
  /// In en, this message translates to:
  /// **'Domain information'**
  String get scanSectionDomain;

  /// No description provided for @scanSectionAi.
  ///
  /// In en, this message translates to:
  /// **'AI assessment'**
  String get scanSectionAi;

  /// No description provided for @scanSectionOther.
  ///
  /// In en, this message translates to:
  /// **'Other checks'**
  String get scanSectionOther;

  /// No description provided for @scanAnalysisStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Analysis status'**
  String get scanAnalysisStatusLabel;

  /// No description provided for @scanAnalysisComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get scanAnalysisComplete;

  /// No description provided for @scanAnalysisPartial.
  ///
  /// In en, this message translates to:
  /// **'Incomplete — some sources did not answer'**
  String get scanAnalysisPartial;

  /// No description provided for @scanAnalysisFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed — no usable evidence'**
  String get scanAnalysisFailed;

  /// No description provided for @scanAnalysisUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get scanAnalysisUnknown;

  /// No description provided for @scanNotAGuarantee.
  ///
  /// In en, this message translates to:
  /// **'These results support your decision. They are not a guarantee that a URL or message is safe.'**
  String get scanNotAGuarantee;

  /// No description provided for @providerNoDetectionCaveat.
  ///
  /// In en, this message translates to:
  /// **'No match is not a guarantee of safety.'**
  String get providerNoDetectionCaveat;

  /// No description provided for @providerExplanationLabel.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get providerExplanationLabel;

  /// No description provided for @providerIndicatorsLabel.
  ///
  /// In en, this message translates to:
  /// **'Indicators'**
  String get providerIndicatorsLabel;

  /// No description provided for @providerRecommendedActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Recommended action'**
  String get providerRecommendedActionLabel;

  /// No description provided for @scanScoreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Risk score unavailable'**
  String get scanScoreUnavailable;

  /// No description provided for @scanConfidenceHigh.
  ///
  /// In en, this message translates to:
  /// **'High confidence'**
  String get scanConfidenceHigh;

  /// No description provided for @scanConfidenceMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium confidence'**
  String get scanConfidenceMedium;

  /// No description provided for @scanConfidenceLow.
  ///
  /// In en, this message translates to:
  /// **'Low confidence'**
  String get scanConfidenceLow;

  /// No description provided for @scanConfidenceNone.
  ///
  /// In en, this message translates to:
  /// **'No confidence'**
  String get scanConfidenceNone;

  /// No description provided for @providerPhishingProbability.
  ///
  /// In en, this message translates to:
  /// **'Phishing probability {value}'**
  String providerPhishingProbability(Object value);

  /// No description provided for @scanReadMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get scanReadMore;

  /// No description provided for @scanReadLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get scanReadLess;

  /// No description provided for @scanAdviceLabel.
  ///
  /// In en, this message translates to:
  /// **'Advice'**
  String get scanAdviceLabel;

  /// No description provided for @scanAdviceSafe.
  ///
  /// In en, this message translates to:
  /// **'Still check who sent it before you open it or enter any information.'**
  String get scanAdviceSafe;

  /// No description provided for @scanAdviceCaution.
  ///
  /// In en, this message translates to:
  /// **'Do not open this address or enter a password or code.'**
  String get scanAdviceCaution;

  /// No description provided for @scanAdviceDanger.
  ///
  /// In en, this message translates to:
  /// **'Do not open this address, do not reply, and do not enter any information.'**
  String get scanAdviceDanger;

  /// No description provided for @scanAdviceUnknown.
  ///
  /// In en, this message translates to:
  /// **'This check is incomplete. Do not treat the address as safe.'**
  String get scanAdviceUnknown;

  /// No description provided for @scanBlockPrompt.
  ///
  /// In en, this message translates to:
  /// **'Do you want to block this address?'**
  String get scanBlockPrompt;

  /// No description provided for @scanBlockAction.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get scanBlockAction;

  /// No description provided for @scanDontBlockAction.
  ///
  /// In en, this message translates to:
  /// **'Don\'t block'**
  String get scanDontBlockAction;

  /// No description provided for @scanBlockedDone.
  ///
  /// In en, this message translates to:
  /// **'Blocked. It will be marked if you check it again.'**
  String get scanBlockedDone;

  /// No description provided for @scanNotBlockedDone.
  ///
  /// In en, this message translates to:
  /// **'Not blocked. Still do not open it.'**
  String get scanNotBlockedDone;

  /// No description provided for @scanProvidersUnavailable.
  ///
  /// In en, this message translates to:
  /// **'VirusTotal, Safe Browsing, WHOIS, and the local AI model are not configured, so they were not used.'**
  String get scanProvidersUnavailable;

  /// No description provided for @findingSafeBrowsingMalware.
  ///
  /// In en, this message translates to:
  /// **'Google Safe Browsing matched this address as malware.'**
  String get findingSafeBrowsingMalware;

  /// No description provided for @findingSafeBrowsingSocial.
  ///
  /// In en, this message translates to:
  /// **'Google Safe Browsing matched this address as social engineering.'**
  String get findingSafeBrowsingSocial;

  /// No description provided for @findingSafeBrowsingUnwanted.
  ///
  /// In en, this message translates to:
  /// **'Google Safe Browsing matched this address as unwanted software.'**
  String get findingSafeBrowsingUnwanted;

  /// No description provided for @findingSafeBrowsingHarmful.
  ///
  /// In en, this message translates to:
  /// **'Google Safe Browsing matched this address as a potentially harmful application.'**
  String get findingSafeBrowsingHarmful;

  /// No description provided for @findingVirusTotalMalicious.
  ///
  /// In en, this message translates to:
  /// **'VirusTotal engines marked this address as malicious.'**
  String get findingVirusTotalMalicious;

  /// No description provided for @findingVirusTotalSuspicious.
  ///
  /// In en, this message translates to:
  /// **'VirusTotal engines marked this address as suspicious.'**
  String get findingVirusTotalSuspicious;

  /// No description provided for @providerVirusTotal.
  ///
  /// In en, this message translates to:
  /// **'VirusTotal'**
  String get providerVirusTotal;

  /// No description provided for @providerSafeBrowsing.
  ///
  /// In en, this message translates to:
  /// **'Google Safe Browsing'**
  String get providerSafeBrowsing;

  /// No description provided for @providerWhois.
  ///
  /// In en, this message translates to:
  /// **'WHOIS'**
  String get providerWhois;

  /// No description provided for @providerLocalModel.
  ///
  /// In en, this message translates to:
  /// **'Local model'**
  String get providerLocalModel;

  /// No description provided for @providerPage.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get providerPage;

  /// No description provided for @providerStatusOpened.
  ///
  /// In en, this message translates to:
  /// **'Opened'**
  String get providerStatusOpened;

  /// No description provided for @providerHttpStatus.
  ///
  /// In en, this message translates to:
  /// **'HTTP {code}'**
  String providerHttpStatus(Object code);

  /// No description provided for @providerPasswordForm.
  ///
  /// In en, this message translates to:
  /// **'The page asks for a password.'**
  String get providerPasswordForm;

  /// No description provided for @providerStatusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get providerStatusUnavailable;

  /// No description provided for @providerStatusError.
  ///
  /// In en, this message translates to:
  /// **'Lookup failed'**
  String get providerStatusError;

  /// No description provided for @providerStatusNoDetection.
  ///
  /// In en, this message translates to:
  /// **'No known threat'**
  String get providerStatusNoDetection;

  /// No description provided for @providerStatusMalicious.
  ///
  /// In en, this message translates to:
  /// **'Threat matched'**
  String get providerStatusMalicious;

  /// No description provided for @providerStatusSuspicious.
  ///
  /// In en, this message translates to:
  /// **'Suspicious'**
  String get providerStatusSuspicious;

  /// No description provided for @providerStatusSkipped.
  ///
  /// In en, this message translates to:
  /// **'Not applicable'**
  String get providerStatusSkipped;

  /// No description provided for @providerStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Still analyzing'**
  String get providerStatusPending;

  /// No description provided for @providerStatusOk.
  ///
  /// In en, this message translates to:
  /// **'Record found'**
  String get providerStatusOk;

  /// No description provided for @providerEngines.
  ///
  /// In en, this message translates to:
  /// **'Malicious {malicious}, suspicious {suspicious}, harmless {harmless}, undetected {undetected}'**
  String providerEngines(
    Object harmless,
    Object malicious,
    Object suspicious,
    Object undetected,
  );

  /// No description provided for @providerRegistrar.
  ///
  /// In en, this message translates to:
  /// **'Registrar: {name}'**
  String providerRegistrar(Object name);

  /// No description provided for @providerRegistered.
  ///
  /// In en, this message translates to:
  /// **'Registered {date}'**
  String providerRegistered(Object date);

  /// No description provided for @providerExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String providerExpires(Object date);

  /// No description provided for @providerAge.
  ///
  /// In en, this message translates to:
  /// **'Age {days} days'**
  String providerAge(Object days);

  /// No description provided for @riskScoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Risk score {score} / 100'**
  String riskScoreLabel(Object score);

  /// No description provided for @findingInvalidLink.
  ///
  /// In en, this message translates to:
  /// **'This does not look like a web address.'**
  String get findingInvalidLink;

  /// No description provided for @findingBlockedTarget.
  ///
  /// In en, this message translates to:
  /// **'This address points to a private or internal target and was not opened.'**
  String get findingBlockedTarget;

  /// No description provided for @findingNotHttps.
  ///
  /// In en, this message translates to:
  /// **'The address does not use a secure https connection.'**
  String get findingNotHttps;

  /// No description provided for @findingIpHost.
  ///
  /// In en, this message translates to:
  /// **'The address uses a numeric host instead of a site name.'**
  String get findingIpHost;

  /// No description provided for @findingUserInfo.
  ///
  /// In en, this message translates to:
  /// **'The address hides extra text before the site name.'**
  String get findingUserInfo;

  /// No description provided for @findingPunycode.
  ///
  /// In en, this message translates to:
  /// **'The site name uses encoded characters that can imitate another name.'**
  String get findingPunycode;

  /// No description provided for @findingLongUrl.
  ///
  /// In en, this message translates to:
  /// **'The address is unusually long.'**
  String get findingLongUrl;

  /// No description provided for @findingManySubdomains.
  ///
  /// In en, this message translates to:
  /// **'The site name has many extra parts.'**
  String get findingManySubdomains;

  /// No description provided for @findingShortener.
  ///
  /// In en, this message translates to:
  /// **'This is a shortened link, so the destination is hidden.'**
  String get findingShortener;

  /// No description provided for @findingSuspiciousWords.
  ///
  /// In en, this message translates to:
  /// **'The address contains words often used to imitate a sign-in page.'**
  String get findingSuspiciousWords;

  /// No description provided for @findingBrandMismatch.
  ///
  /// In en, this message translates to:
  /// **'The address mentions a known brand but is not that brand\'s site.'**
  String get findingBrandMismatch;

  /// No description provided for @findingHiddenDestination.
  ///
  /// In en, this message translates to:
  /// **'The address hides a different destination inside its parameters.'**
  String get findingHiddenDestination;

  /// No description provided for @findingEmailUrgency.
  ///
  /// In en, this message translates to:
  /// **'The message pushes you to act immediately.'**
  String get findingEmailUrgency;

  /// No description provided for @findingEmailCredentials.
  ///
  /// In en, this message translates to:
  /// **'The message asks for a password, code, or card number.'**
  String get findingEmailCredentials;

  /// No description provided for @findingEmailThreat.
  ///
  /// In en, this message translates to:
  /// **'The message threatens to close or block an account.'**
  String get findingEmailThreat;

  /// No description provided for @findingEmailLink.
  ///
  /// In en, this message translates to:
  /// **'The message contains a link with its own warning signs.'**
  String get findingEmailLink;

  /// No description provided for @accountOverview.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountOverview;

  /// No description provided for @mockModeBanner.
  ///
  /// In en, this message translates to:
  /// **'Preview mode. Accounts stay on this device until you connect the API.'**
  String get mockModeBanner;

  /// No description provided for @userManagement.
  ///
  /// In en, this message translates to:
  /// **'User management'**
  String get userManagement;

  /// No description provided for @searchUsers.
  ///
  /// In en, this message translates to:
  /// **'Search by name, email, or phone'**
  String get searchUsers;

  /// No description provided for @allUsers.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allUsers;

  /// No description provided for @activeStatus.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeStatus;

  /// No description provided for @bannedStatus.
  ///
  /// In en, this message translates to:
  /// **'Banned'**
  String get bannedStatus;

  /// No description provided for @inactiveStatus.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactiveStatus;

  /// No description provided for @pendingStatus.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pendingStatus;

  /// No description provided for @editUser.
  ///
  /// In en, this message translates to:
  /// **'Account details'**
  String get editUser;

  /// No description provided for @banUser.
  ///
  /// In en, this message translates to:
  /// **'Ban'**
  String get banUser;

  /// No description provided for @unbanUser.
  ///
  /// In en, this message translates to:
  /// **'Remove ban'**
  String get unbanUser;

  /// No description provided for @deleteUser.
  ///
  /// In en, this message translates to:
  /// **'Disable account'**
  String get deleteUser;

  /// No description provided for @eraseUser.
  ///
  /// In en, this message translates to:
  /// **'Erase account'**
  String get eraseUser;

  /// No description provided for @activateUser.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get activateUser;

  /// No description provided for @deactivateUser.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get deactivateUser;

  /// No description provided for @confirmBan.
  ///
  /// In en, this message translates to:
  /// **'Ban this account? Sign-in stops. Account data is kept.'**
  String get confirmBan;

  /// No description provided for @confirmUnban.
  ///
  /// In en, this message translates to:
  /// **'Remove the ban and allow this account to sign in?'**
  String get confirmUnban;

  /// No description provided for @confirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Disable this account (soft delete)? The person cannot sign in. Gmail, scans, and OTP history are kept. This is not permanent erasure.'**
  String get confirmDelete;

  /// No description provided for @confirmEraseUser.
  ///
  /// In en, this message translates to:
  /// **'Permanently erase this account? Scans and Gmail data for this user are removed, identity fields are anonymized, and this cannot be undone from the app.'**
  String get confirmEraseUser;

  /// No description provided for @confirmDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate this account? Sign-in stops. Data is kept.'**
  String get confirmDeactivate;

  /// No description provided for @confirmActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate this account?'**
  String get confirmActivate;

  /// No description provided for @userUpdated.
  ///
  /// In en, this message translates to:
  /// **'Account updated'**
  String get userUpdated;

  /// No description provided for @userBanned.
  ///
  /// In en, this message translates to:
  /// **'Account banned'**
  String get userBanned;

  /// No description provided for @userUnbanned.
  ///
  /// In en, this message translates to:
  /// **'Ban removed'**
  String get userUnbanned;

  /// No description provided for @userDeleted.
  ///
  /// In en, this message translates to:
  /// **'Account disabled'**
  String get userDeleted;

  /// No description provided for @userErased.
  ///
  /// In en, this message translates to:
  /// **'Account erased'**
  String get userErased;

  /// No description provided for @userActivated.
  ///
  /// In en, this message translates to:
  /// **'Account activated'**
  String get userActivated;

  /// No description provided for @userDeactivated.
  ///
  /// In en, this message translates to:
  /// **'Account deactivated'**
  String get userDeactivated;

  /// No description provided for @roleUpdated.
  ///
  /// In en, this message translates to:
  /// **'Role updated'**
  String get roleUpdated;

  /// No description provided for @changeRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get changeRole;

  /// No description provided for @cannotChangeSelf.
  ///
  /// In en, this message translates to:
  /// **'You cannot change your own access.'**
  String get cannotChangeSelf;

  /// No description provided for @noUsersFound.
  ///
  /// In en, this message translates to:
  /// **'No accounts match this search'**
  String get noUsersFound;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get actions;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @joined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get joined;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordChanged;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @roleUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get roleUser;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @memberSince.
  ///
  /// In en, this message translates to:
  /// **'Member since'**
  String get memberSince;

  /// No description provided for @accountStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get accountStatus;

  /// No description provided for @personalInformation.
  ///
  /// In en, this message translates to:
  /// **'Personal information'**
  String get personalInformation;

  /// No description provided for @securitySettings.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get securitySettings;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get theme;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkMode;

  /// No description provided for @lightMode.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightMode;

  /// No description provided for @systemMode.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemMode;

  /// No description provided for @accountSettings.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSettings;

  /// No description provided for @security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get security;

  /// No description provided for @biometricLogin.
  ///
  /// In en, this message translates to:
  /// **'Biometric Login'**
  String get biometricLogin;

  /// No description provided for @enableBiometricLogin.
  ///
  /// In en, this message translates to:
  /// **'Enable Biometric Login'**
  String get enableBiometricLogin;

  /// No description provided for @disableBiometricLogin.
  ///
  /// In en, this message translates to:
  /// **'Disable Biometric Login'**
  String get disableBiometricLogin;

  /// No description provided for @biometricEnabled.
  ///
  /// In en, this message translates to:
  /// **'Biometric login enabled successfully.'**
  String get biometricEnabled;

  /// No description provided for @biometricDisabled.
  ///
  /// In en, this message translates to:
  /// **'Biometric login disabled.'**
  String get biometricDisabled;

  /// No description provided for @biometricFailed.
  ///
  /// In en, this message translates to:
  /// **'Biometric authentication failed. Please try again.'**
  String get biometricFailed;

  /// No description provided for @biometricUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Biometric authentication is not available on this device.'**
  String get biometricUnavailable;

  /// No description provided for @biometricCancelled.
  ///
  /// In en, this message translates to:
  /// **'Authentication was cancelled.'**
  String get biometricCancelled;

  /// No description provided for @biometricNotEnrolled.
  ///
  /// In en, this message translates to:
  /// **'No fingerprint or Face ID is enrolled on this device.'**
  String get biometricNotEnrolled;

  /// No description provided for @biometricLockout.
  ///
  /// In en, this message translates to:
  /// **'Too many biometric attempts. Use your password to sign in.'**
  String get biometricLockout;

  /// No description provided for @biometricEnrollmentChanged.
  ///
  /// In en, this message translates to:
  /// **'Biometric enrollment changed. Sign in with your password, then turn biometric login on again.'**
  String get biometricEnrollmentChanged;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get sessionExpired;

  /// No description provided for @signInWithFace.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Face ID'**
  String get signInWithFace;

  /// No description provided for @signInWithFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Sign in with fingerprint'**
  String get signInWithFingerprint;

  /// No description provided for @orDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get orDivider;

  /// No description provided for @useFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Use Fingerprint'**
  String get useFingerprint;

  /// No description provided for @useFaceId.
  ///
  /// In en, this message translates to:
  /// **'Use Face ID'**
  String get useFaceId;

  /// No description provided for @biometricStatusOn.
  ///
  /// In en, this message translates to:
  /// **'Biometric login is on.'**
  String get biometricStatusOn;

  /// No description provided for @biometricStatusOff.
  ///
  /// In en, this message translates to:
  /// **'Biometric login is off.'**
  String get biometricStatusOff;

  /// No description provided for @biometricTurnOnFirst.
  ///
  /// In en, this message translates to:
  /// **'Biometric login is off. Sign in with your password, then turn it on in Settings.'**
  String get biometricTurnOnFirst;

  /// No description provided for @biometricPromptEnable.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to enable biometric login for Cyber Sense'**
  String get biometricPromptEnable;

  /// No description provided for @biometricPromptDisable.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to turn off biometric login'**
  String get biometricPromptDisable;

  /// No description provided for @biometricPromptSignIn.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to sign in to Cyber Sense'**
  String get biometricPromptSignIn;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyPolicy;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get termsOfService;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Log out of Cyber Sense on this device?'**
  String get logoutConfirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get error;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get success;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get noData;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get selectLanguage;

  /// No description provided for @selectTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get selectTheme;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @aboutBody.
  ///
  /// In en, this message translates to:
  /// **'Cyber Sense is a cybersecurity application foundation: accounts, verification, sessions, and roles. Security tools can be added later without replacing this structure.'**
  String get aboutBody;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'Passwords are stored only as Argon2 hashes on the server. Verification codes are stored as hashes and expire after a short time. This device keeps session tokens in secure storage when you choose Remember me.'**
  String get privacyBody;

  /// No description provided for @termsBody.
  ///
  /// In en, this message translates to:
  /// **'Use the account issued to you. Admins manage access for the workspace. Do not share verification codes.'**
  String get termsBody;

  /// No description provided for @loginActivity.
  ///
  /// In en, this message translates to:
  /// **'Login activity'**
  String get loginActivity;

  /// No description provided for @activityHint.
  ///
  /// In en, this message translates to:
  /// **'Recent sign-in attempts for your account.'**
  String get activityHint;

  /// No description provided for @adminActivityHint.
  ///
  /// In en, this message translates to:
  /// **'Recent sign-in attempts across the workspace.'**
  String get adminActivityHint;

  /// No description provided for @loginTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get loginTime;

  /// No description provided for @device.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get device;

  /// No description provided for @ipAddress.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get ipAddress;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @loginSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get loginSuccess;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get loginFailed;

  /// No description provided for @noActivity.
  ///
  /// In en, this message translates to:
  /// **'No sign-in activity yet'**
  String get noActivity;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @unknownDevice.
  ///
  /// In en, this message translates to:
  /// **'Unknown device'**
  String get unknownDevice;

  /// No description provided for @sessionManagement.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get sessionManagement;

  /// No description provided for @sessionsHint.
  ///
  /// In en, this message translates to:
  /// **'Devices that can still refresh this account.'**
  String get sessionsHint;

  /// No description provided for @activeSessions.
  ///
  /// In en, this message translates to:
  /// **'Active sessions'**
  String get activeSessions;

  /// No description provided for @endSession.
  ///
  /// In en, this message translates to:
  /// **'End session'**
  String get endSession;

  /// No description provided for @endAllSessions.
  ///
  /// In en, this message translates to:
  /// **'End all sessions'**
  String get endAllSessions;

  /// No description provided for @currentSession.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get currentSession;

  /// No description provided for @confirmEndSession.
  ///
  /// In en, this message translates to:
  /// **'End this session?'**
  String get confirmEndSession;

  /// No description provided for @confirmEndAllSessions.
  ///
  /// In en, this message translates to:
  /// **'End every session, including this one?'**
  String get confirmEndAllSessions;

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Session ended'**
  String get sessionEnded;

  /// No description provided for @allSessionsEnded.
  ///
  /// In en, this message translates to:
  /// **'All sessions ended'**
  String get allSessionsEnded;

  /// No description provided for @noSessions.
  ///
  /// In en, this message translates to:
  /// **'No active sessions'**
  String get noSessions;

  /// No description provided for @lastActive.
  ///
  /// In en, this message translates to:
  /// **'Last active'**
  String get lastActive;

  /// No description provided for @started.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get started;

  /// No description provided for @validationRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get validationRequired;

  /// No description provided for @validationEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get validationEmail;

  /// No description provided for @validationPassword.
  ///
  /// In en, this message translates to:
  /// **'Use 9 to 16 characters'**
  String get validationPassword;

  /// No description provided for @validationPasswordMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get validationPasswordMatch;

  /// No description provided for @validationPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get validationPhone;

  /// No description provided for @validationOmanPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter 8 digits starting with 7 or 9'**
  String get validationOmanPhone;

  /// No description provided for @validationOmanStart.
  ///
  /// In en, this message translates to:
  /// **'Phone number must start with 7 or 9'**
  String get validationOmanStart;

  /// No description provided for @validationName.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get validationName;

  /// No description provided for @validationOtp.
  ///
  /// In en, this message translates to:
  /// **'Enter all 6 digits'**
  String get validationOtp;

  /// No description provided for @validationPasswordStrength.
  ///
  /// In en, this message translates to:
  /// **'Use 9–16 characters with upper and lower case, a number, and an allowed symbol'**
  String get validationPasswordStrength;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect'**
  String get invalidCredentials;

  /// No description provided for @accountLocked.
  ///
  /// In en, this message translates to:
  /// **'Your account is temporarily locked due to multiple failed login attempts. Please try again later.'**
  String get accountLocked;

  /// No description provided for @accountLockedOneMinute.
  ///
  /// In en, this message translates to:
  /// **'Your account is temporarily locked due to multiple failed login attempts. Please try again later. Time remaining: 1 minute.'**
  String get accountLockedOneMinute;

  /// No description provided for @accountLockedRemaining.
  ///
  /// In en, this message translates to:
  /// **'Your account is temporarily locked due to multiple failed login attempts. Please try again later. Time remaining: {minutes} minutes.'**
  String accountLockedRemaining(int minutes);

  /// No description provided for @accountBanned.
  ///
  /// In en, this message translates to:
  /// **'This account is banned'**
  String get accountBanned;

  /// No description provided for @accountInactive.
  ///
  /// In en, this message translates to:
  /// **'This account is inactive'**
  String get accountInactive;

  /// No description provided for @tooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Request a new code.'**
  String get tooManyAttempts;

  /// No description provided for @otpLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many incorrect codes. Verification is paused for 15 minutes.'**
  String get otpLocked;

  /// No description provided for @resendTooSoon.
  ///
  /// In en, this message translates to:
  /// **'Please wait before requesting another code'**
  String get resendTooSoon;

  /// No description provided for @phoneNotFound.
  ///
  /// In en, this message translates to:
  /// **'No account uses this WhatsApp number'**
  String get phoneNotFound;

  /// No description provided for @emailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists'**
  String get emailInUse;

  /// No description provided for @phoneInUse.
  ///
  /// In en, this message translates to:
  /// **'An account with this phone number already exists'**
  String get phoneInUse;

  /// No description provided for @otpSendFailed.
  ///
  /// In en, this message translates to:
  /// **'The code could not be sent. Try again.'**
  String get otpSendFailed;

  /// No description provided for @forbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to this action'**
  String get forbidden;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'Network error. Check your connection.'**
  String get networkError;

  /// No description provided for @serverError.
  ///
  /// In en, this message translates to:
  /// **'The server could not complete this request.'**
  String get serverError;

  /// No description provided for @unauthorizedError.
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Sign in again.'**
  String get unauthorizedError;

  /// No description provided for @unknownError.
  ///
  /// In en, this message translates to:
  /// **'Something unexpected happened'**
  String get unknownError;

  /// No description provided for @homeHello.
  ///
  /// In en, this message translates to:
  /// **'Hello 👋'**
  String get homeHello;

  /// No description provided for @homeHelloName.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name} 👋'**
  String homeHelloName(String name);

  /// No description provided for @homeStay.
  ///
  /// In en, this message translates to:
  /// **'Stay informed. Stay secure.'**
  String get homeStay;

  /// No description provided for @homeBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Together for a Safer\nDigital World'**
  String get homeBannerTitle;

  /// No description provided for @homeBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Your digital safety starts\nwith one smart check.'**
  String get homeBannerBody;

  /// No description provided for @homeServices.
  ///
  /// In en, this message translates to:
  /// **'Our Services'**
  String get homeServices;

  /// No description provided for @homeEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Email Security'**
  String get homeEmailTitle;

  /// No description provided for @homeEmailBody.
  ///
  /// In en, this message translates to:
  /// **'Analyze suspicious\nemails.'**
  String get homeEmailBody;

  /// No description provided for @homeLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Link Security'**
  String get homeLinkTitle;

  /// No description provided for @homeLinkBody.
  ///
  /// In en, this message translates to:
  /// **'Check links and URLs\nfor threats.'**
  String get homeLinkBody;

  /// No description provided for @homeTipsTitle.
  ///
  /// In en, this message translates to:
  /// **'Security Tips'**
  String get homeTipsTitle;

  /// No description provided for @homeTipsBody.
  ///
  /// In en, this message translates to:
  /// **'Learn how to spot\nphishing and stay safe.'**
  String get homeTipsBody;

  /// No description provided for @homeNewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Security News'**
  String get homeNewsTitle;

  /// No description provided for @homeNewsBody.
  ///
  /// In en, this message translates to:
  /// **'Stay updated with the\nlatest cybersecurity news.'**
  String get homeNewsBody;

  /// No description provided for @tipSender.
  ///
  /// In en, this message translates to:
  /// **'Look at the sender address before you trust a message.'**
  String get tipSender;

  /// No description provided for @tipUnexpectedLink.
  ///
  /// In en, this message translates to:
  /// **'Do not open a link that asks you to sign in from an unexpected message.'**
  String get tipUnexpectedLink;

  /// No description provided for @tipNoPassword.
  ///
  /// In en, this message translates to:
  /// **'A real bank or service will not ask for your password over WhatsApp.'**
  String get tipNoPassword;

  /// No description provided for @tipUrgency.
  ///
  /// In en, this message translates to:
  /// **'Urgency is a common phishing trick. Pause before you tap.'**
  String get tipUrgency;

  /// No description provided for @newsBrand.
  ///
  /// In en, this message translates to:
  /// **'Phishing messages often copy a familiar brand name.'**
  String get newsBrand;

  /// No description provided for @newsShortLink.
  ///
  /// In en, this message translates to:
  /// **'Short links can hide the real website address.'**
  String get newsShortLink;

  /// No description provided for @newsSecondCheck.
  ///
  /// In en, this message translates to:
  /// **'Turn on a second sign-in check for important accounts.'**
  String get newsSecondCheck;

  /// No description provided for @newsReviewActivity.
  ///
  /// In en, this message translates to:
  /// **'Review recent sign-in activity if a message feels wrong.'**
  String get newsReviewActivity;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get navScan;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @navTips.
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get navTips;

  /// No description provided for @navNews.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get navNews;

  /// No description provided for @navAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get navAccount;

  /// No description provided for @homeMenuSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeMenuSettings;

  /// No description provided for @homeMenuActivity.
  ///
  /// In en, this message translates to:
  /// **'Login activity'**
  String get homeMenuActivity;

  /// No description provided for @privacyScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyScreenTitle;

  /// No description provided for @privacyIntro.
  ///
  /// In en, this message translates to:
  /// **'We value your privacy. This policy explains how Cyber Sense collects, uses, and protects your information when you use our application.'**
  String get privacyIntro;

  /// No description provided for @privacyCollectTitle.
  ///
  /// In en, this message translates to:
  /// **'1. Information We Collect'**
  String get privacyCollectTitle;

  /// No description provided for @privacyCollectBody.
  ///
  /// In en, this message translates to:
  /// **'For account registration, we collect your name, email address, and phone number.\n\nWhen you submit an email or link for scanning, we process its content to perform the security check. We do not store the submitted email content.\n\nWe only store scan results and related findings needed to display your reports.'**
  String get privacyCollectBody;

  /// No description provided for @privacyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'2. Email Scanning'**
  String get privacyEmailTitle;

  /// No description provided for @privacyEmailBody.
  ///
  /// In en, this message translates to:
  /// **'Email content is analysed using the Qwen AI model running locally within our system. The email content is not shared with external AI services.'**
  String get privacyEmailBody;

  /// No description provided for @privacyLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'3. Link Scanning'**
  String get privacyLinkTitle;

  /// No description provided for @privacyLinkBody.
  ///
  /// In en, this message translates to:
  /// **'When you submit a link, Cyber Sense checks it using VirusTotal and Google Safe Browsing to identify websites that may be unsafe or harmful.\n\nWe also use WHOIS to retrieve information about the website\'s domain, such as its registration date and registrar details.\n\nThe submitted link and domain information are used to perform the checks and generate your scan results.'**
  String get privacyLinkBody;

  /// No description provided for @privacyUseTitle.
  ///
  /// In en, this message translates to:
  /// **'4. How We Use Your Information'**
  String get privacyUseTitle;

  /// No description provided for @privacyUseBody.
  ///
  /// In en, this message translates to:
  /// **'We use your information to:\n\nCreate and manage user accounts.\n\nSend WhatsApp verification codes.\n\nAnalyse submitted emails and check links.\n\nDisplay scan results and reports.\n\nMaintain and improve the application\'s functionality.'**
  String get privacyUseBody;

  /// No description provided for @privacyRetentionTitle.
  ///
  /// In en, this message translates to:
  /// **'5. Data Retention'**
  String get privacyRetentionTitle;

  /// No description provided for @privacyRetentionBody.
  ///
  /// In en, this message translates to:
  /// **'Email content is not saved in our database after analysis.\n\nOnly scan results and related findings are saved and displayed on the Report page in the application and in the Admin Panel.'**
  String get privacyRetentionBody;

  /// No description provided for @privacyShareTitle.
  ///
  /// In en, this message translates to:
  /// **'6. Data Sharing'**
  String get privacyShareTitle;

  /// No description provided for @privacyShareBody.
  ///
  /// In en, this message translates to:
  /// **'We do not sell your personal information.\nEmail Analysis: Email content is analysed locally using Qwen AI. Email content is not shared with external threat intelligence services.\nThreat Intelligence: URLs extracted from submitted emails are checked using VirusTotal and Google Safe Browsing to identify potentially harmful or unsafe websites.\nWHOIS Lookup: WHOIS is used to retrieve domain registration information, such as domain registration dates and registrar details.\nData Privacy: Only the URLs required for threat intelligence checks are shared with the respective external services. Email content and attachments are not shared with these services.'**
  String get privacyShareBody;

  /// No description provided for @privacyRightsTitle.
  ///
  /// In en, this message translates to:
  /// **'7. Your Rights'**
  String get privacyRightsTitle;

  /// No description provided for @privacyRightsBody.
  ///
  /// In en, this message translates to:
  /// **'You have the right to:\n\nView and update your account information.\n\nView your scan reports.\n\nRequest deletion of your account and associated information.'**
  String get privacyRightsBody;

  /// No description provided for @privacyContactTitle.
  ///
  /// In en, this message translates to:
  /// **'8. Contact Us'**
  String get privacyContactTitle;

  /// No description provided for @privacyContactBody.
  ///
  /// In en, this message translates to:
  /// **'If you have any questions or concerns about this Privacy Policy, please contact us:'**
  String get privacyContactBody;

  /// No description provided for @privacyContactEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get privacyContactEmailLabel;

  /// No description provided for @continueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as Guest'**
  String get continueAsGuest;

  /// No description provided for @guestHello.
  ///
  /// In en, this message translates to:
  /// **'You are browsing as a guest'**
  String get guestHello;

  /// No description provided for @guestBody.
  ///
  /// In en, this message translates to:
  /// **'Scans from this visit stay with this session and are deleted when you leave or after 24 hours.'**
  String get guestBody;

  /// No description provided for @guestCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get guestCreateAccount;

  /// No description provided for @guestTransferTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep these scans?'**
  String get guestTransferTitle;

  /// No description provided for @guestTransferBody.
  ///
  /// In en, this message translates to:
  /// **'Move the reports from this guest visit to the new account. If you skip this, they stay only until the guest session expires.'**
  String get guestTransferBody;

  /// No description provided for @guestTransferYes.
  ///
  /// In en, this message translates to:
  /// **'Move reports'**
  String get guestTransferYes;

  /// No description provided for @guestTransferNo.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get guestTransferNo;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Erase account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'This permanently erases your account: scan reports and Gmail connection data for you are removed, and identity fields are anonymized. This cannot be undone.'**
  String get deleteAccountConfirm;

  /// No description provided for @consentRequired.
  ///
  /// In en, this message translates to:
  /// **'Accept the privacy policy before continuing.'**
  String get consentRequired;

  /// No description provided for @guestExpired.
  ///
  /// In en, this message translates to:
  /// **'This guest visit has ended.'**
  String get guestExpired;

  /// No description provided for @privacyAgree.
  ///
  /// In en, this message translates to:
  /// **'I have read and agree to the Privacy Policy.'**
  String get privacyAgree;

  /// No description provided for @privacyAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get privacyAccept;

  /// No description provided for @privacyDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get privacyDecline;

  /// No description provided for @privacyMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Message'**
  String get privacyMessageTitle;

  /// No description provided for @privacyMessageBody1.
  ///
  /// In en, this message translates to:
  /// **'Cyber Sense helps you check email addresses and links to make sure they are safe and not harmful.'**
  String get privacyMessageBody1;

  /// No description provided for @privacyMessageBody2.
  ///
  /// In en, this message translates to:
  /// **'By using Cyber Sense, you agree to let the app check the email addresses and links you submit.'**
  String get privacyMessageBody2;

  /// No description provided for @privacyMessageReadMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get privacyMessageReadMore;

  /// No description provided for @privacyMessageAgree.
  ///
  /// In en, this message translates to:
  /// **'I have read and agree to the Privacy Message.'**
  String get privacyMessageAgree;

  /// No description provided for @privacyNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Notice'**
  String get privacyNoticeTitle;

  /// No description provided for @privacyNoticeCollect.
  ///
  /// In en, this message translates to:
  /// **'CyberSense collects your account information and checks the emails and links you submit to help identify online threats.'**
  String get privacyNoticeCollect;

  /// No description provided for @privacyNoticeAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Email content is analysed using the Qwen AI model to check whether an email is real or trying to trick you. Links and website addresses are checked using VirusTotal and Google Safe Browsing to identify harmful or unsafe websites. WHOIS is also used to retrieve domain registration information, such as the domain\'s registration date and details.'**
  String get privacyNoticeAnalysis;

  /// No description provided for @privacyNoticeRetention.
  ///
  /// In en, this message translates to:
  /// **'Your email content is not saved after the analysis is complete. Your scan results are displayed on the Report page, where you can view the results of your scan directly in the application.'**
  String get privacyNoticeRetention;

  /// No description provided for @privacyNoticePurpose.
  ///
  /// In en, this message translates to:
  /// **'Your information is used to provide the scanning service and display your results.'**
  String get privacyNoticePurpose;

  /// No description provided for @privacyNoticeDetails.
  ///
  /// In en, this message translates to:
  /// **'For more information about how your data is handled and your privacy rights, please read our '**
  String get privacyNoticeDetails;

  /// No description provided for @privacyNoticePolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyNoticePolicy;

  /// No description provided for @privacyNoticeContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get privacyNoticeContact;

  /// No description provided for @scanEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan Email'**
  String get scanEmailTitle;

  /// No description provided for @scanEmailIntro.
  ///
  /// In en, this message translates to:
  /// **'Check an email for phishing, malware,\nor other threats.'**
  String get scanEmailIntro;

  /// No description provided for @scanEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get scanEmailLabel;

  /// No description provided for @scanEmailAction.
  ///
  /// In en, this message translates to:
  /// **'Scan Email'**
  String get scanEmailAction;

  /// No description provided for @scanEmailInfo.
  ///
  /// In en, this message translates to:
  /// **'We\'ll analyze the email for suspicious signs\nand potential threats.'**
  String get scanEmailInfo;

  /// No description provided for @scanEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter an email address.'**
  String get scanEmailRequired;

  /// No description provided for @scanEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get scanEmailInvalid;

  /// No description provided for @newsScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get newsScreenTitle;

  /// No description provided for @newsScreenIntro.
  ///
  /// In en, this message translates to:
  /// **'Latest cybersecurity news and\nupdates from trusted sources.'**
  String get newsScreenIntro;

  /// No description provided for @newsLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest News'**
  String get newsLatest;

  /// No description provided for @newsViewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get newsViewAll;

  /// No description provided for @newsAllTitle.
  ///
  /// In en, this message translates to:
  /// **'All news'**
  String get newsAllTitle;

  /// No description provided for @newsCategory.
  ///
  /// In en, this message translates to:
  /// **'Cybersecurity'**
  String get newsCategory;

  /// No description provided for @newsSampleBanner.
  ///
  /// In en, this message translates to:
  /// **'Sample article for this screen. It is not a verified news report.'**
  String get newsSampleBanner;

  /// No description provided for @newsMissing.
  ///
  /// In en, this message translates to:
  /// **'This article is not available.'**
  String get newsMissing;

  /// No description provided for @newsSourceAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get newsSourceAdmin;

  /// No description provided for @newsSourceExternal.
  ///
  /// In en, this message translates to:
  /// **'External'**
  String get newsSourceExternal;

  /// No description provided for @intelTabNews.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get intelTabNews;

  /// No description provided for @intelTabVulns.
  ///
  /// In en, this message translates to:
  /// **'Vulnerabilities'**
  String get intelTabVulns;

  /// No description provided for @intelStatsArticles.
  ///
  /// In en, this message translates to:
  /// **'Articles'**
  String get intelStatsArticles;

  /// No description provided for @intelStatsCyber.
  ///
  /// In en, this message translates to:
  /// **'Cybersecurity'**
  String get intelStatsCyber;

  /// No description provided for @intelStatsTech.
  ///
  /// In en, this message translates to:
  /// **'Technology'**
  String get intelStatsTech;

  /// No description provided for @intelStatsCves.
  ///
  /// In en, this message translates to:
  /// **'CVEs'**
  String get intelStatsCves;

  /// No description provided for @intelStatsKev.
  ///
  /// In en, this message translates to:
  /// **'Known exploited'**
  String get intelStatsKev;

  /// No description provided for @intelFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get intelFilterAll;

  /// No description provided for @intelFilterCyber.
  ///
  /// In en, this message translates to:
  /// **'Cybersecurity'**
  String get intelFilterCyber;

  /// No description provided for @intelFilterTech.
  ///
  /// In en, this message translates to:
  /// **'Technology'**
  String get intelFilterTech;

  /// No description provided for @intelFilterAi.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get intelFilterAi;

  /// No description provided for @intelFilterMalware.
  ///
  /// In en, this message translates to:
  /// **'Malware'**
  String get intelFilterMalware;

  /// No description provided for @intelFilterRansomware.
  ///
  /// In en, this message translates to:
  /// **'Ransomware'**
  String get intelFilterRansomware;

  /// No description provided for @intelFilterPhishing.
  ///
  /// In en, this message translates to:
  /// **'Phishing'**
  String get intelFilterPhishing;

  /// No description provided for @intelFilterVulns.
  ///
  /// In en, this message translates to:
  /// **'Vulnerabilities'**
  String get intelFilterVulns;

  /// No description provided for @intelFilterArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get intelFilterArabic;

  /// No description provided for @intelFilterEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get intelFilterEnglish;

  /// No description provided for @intelSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get intelSearch;

  /// No description provided for @intelEmpty.
  ///
  /// In en, this message translates to:
  /// **'No items from the connected sources yet.'**
  String get intelEmpty;

  /// No description provided for @intelError.
  ///
  /// In en, this message translates to:
  /// **'The news service could not be reached.'**
  String get intelError;

  /// No description provided for @intelOffline.
  ///
  /// In en, this message translates to:
  /// **'Connect to the server to load news. Sample articles are not shown here.'**
  String get intelOffline;

  /// No description provided for @intelExternal.
  ///
  /// In en, this message translates to:
  /// **'This item comes from an outside source, not from Cyber Sense.'**
  String get intelExternal;

  /// No description provided for @intelReadMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get intelReadMore;

  /// No description provided for @intelLanguageAr.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get intelLanguageAr;

  /// No description provided for @intelLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get intelLanguageEn;

  /// No description provided for @intelEpssNote.
  ///
  /// In en, this message translates to:
  /// **'EPSS is an exploitation probability. It is not proof of an attack.'**
  String get intelEpssNote;

  /// No description provided for @intelKevYes.
  ///
  /// In en, this message translates to:
  /// **'Known exploited'**
  String get intelKevYes;

  /// No description provided for @intelKevNo.
  ///
  /// In en, this message translates to:
  /// **'Not in the KEV catalog'**
  String get intelKevNo;

  /// No description provided for @intelSortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get intelSortNewest;

  /// No description provided for @intelSortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest'**
  String get intelSortOldest;

  /// No description provided for @intelRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get intelRefresh;

  /// No description provided for @intelPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get intelPrevious;

  /// No description provided for @intelNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get intelNext;

  /// No description provided for @intelCvss.
  ///
  /// In en, this message translates to:
  /// **'CVSS'**
  String get intelCvss;

  /// No description provided for @intelEpss.
  ///
  /// In en, this message translates to:
  /// **'EPSS'**
  String get intelEpss;

  /// No description provided for @catRansomware.
  ///
  /// In en, this message translates to:
  /// **'Ransomware'**
  String get catRansomware;

  /// No description provided for @catZeroDay.
  ///
  /// In en, this message translates to:
  /// **'Zero-day'**
  String get catZeroDay;

  /// No description provided for @catPhishing.
  ///
  /// In en, this message translates to:
  /// **'Phishing'**
  String get catPhishing;

  /// No description provided for @catMalware.
  ///
  /// In en, this message translates to:
  /// **'Malware'**
  String get catMalware;

  /// No description provided for @catBreach.
  ///
  /// In en, this message translates to:
  /// **'Data breach'**
  String get catBreach;

  /// No description provided for @catVuln.
  ///
  /// In en, this message translates to:
  /// **'Vulnerability'**
  String get catVuln;

  /// No description provided for @catAttack.
  ///
  /// In en, this message translates to:
  /// **'Cyber attack'**
  String get catAttack;

  /// No description provided for @catAi.
  ///
  /// In en, this message translates to:
  /// **'Artificial intelligence'**
  String get catAi;

  /// No description provided for @catPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get catPrivacy;

  /// No description provided for @catNetwork.
  ///
  /// In en, this message translates to:
  /// **'Networking'**
  String get catNetwork;

  /// No description provided for @catSoftware.
  ///
  /// In en, this message translates to:
  /// **'Software'**
  String get catSoftware;

  /// No description provided for @catCyber.
  ///
  /// In en, this message translates to:
  /// **'Cybersecurity'**
  String get catCyber;

  /// No description provided for @catTech.
  ///
  /// In en, this message translates to:
  /// **'Technology'**
  String get catTech;

  /// No description provided for @newsPhishingTitle.
  ///
  /// In en, this message translates to:
  /// **'Rising Phishing Attacks\nTarget Online Accounts'**
  String get newsPhishingTitle;

  /// No description provided for @newsPhishingSource.
  ///
  /// In en, this message translates to:
  /// **'Cybersecurity News'**
  String get newsPhishingSource;

  /// No description provided for @newsPhishingDate.
  ///
  /// In en, this message translates to:
  /// **'Jan 25, 2025'**
  String get newsPhishingDate;

  /// No description provided for @newsPhishingBody.
  ///
  /// In en, this message translates to:
  /// **'Phishing messages try to look like a bank, a shop, or a company you already know. Check the sender, look at the address before you tap, and never send a password or a one-time code.'**
  String get newsPhishingBody;

  /// No description provided for @newsUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Major Security Update\nReleased to Fix Vulnerabilities'**
  String get newsUpdateTitle;

  /// No description provided for @newsUpdateSource.
  ///
  /// In en, this message translates to:
  /// **'Tech Security'**
  String get newsUpdateSource;

  /// No description provided for @newsUpdateDate.
  ///
  /// In en, this message translates to:
  /// **'Jan 22, 2025'**
  String get newsUpdateDate;

  /// No description provided for @newsUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'Install updates from the official store or the vendor’s own site. Updates close known holes in apps and devices. Skip files sent by email or by someone you do not know.'**
  String get newsUpdateBody;

  /// No description provided for @newsMalwareTitle.
  ///
  /// In en, this message translates to:
  /// **'New Malware Campaign\nSpreads via Email'**
  String get newsMalwareTitle;

  /// No description provided for @newsMalwareSource.
  ///
  /// In en, this message translates to:
  /// **'Security Today'**
  String get newsMalwareSource;

  /// No description provided for @newsMalwareDate.
  ///
  /// In en, this message translates to:
  /// **'Jan 20, 2025'**
  String get newsMalwareDate;

  /// No description provided for @newsMalwareBody.
  ///
  /// In en, this message translates to:
  /// **'Unexpected attachments and links are a common way harmful files travel. Do not open a file you were not expecting, even if the message uses a familiar name.'**
  String get newsMalwareBody;

  /// No description provided for @newsCloudTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud Security Risks on\nthe Rise'**
  String get newsCloudTitle;

  /// No description provided for @newsCloudSource.
  ///
  /// In en, this message translates to:
  /// **'IT News'**
  String get newsCloudSource;

  /// No description provided for @newsCloudDate.
  ///
  /// In en, this message translates to:
  /// **'Jan 18, 2025'**
  String get newsCloudDate;

  /// No description provided for @newsCloudBody.
  ///
  /// In en, this message translates to:
  /// **'Cloud accounts hold mail, files, and photos. Use a unique password and turn on two-step sign-in. Review recent sign-in activity if something looks unfamiliar.'**
  String get newsCloudBody;

  /// No description provided for @tipsScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get tipsScreenTitle;

  /// No description provided for @tipsBadge.
  ///
  /// In en, this message translates to:
  /// **'Essential cybersecurity tips'**
  String get tipsBadge;

  /// No description provided for @tipsActions.
  ///
  /// In en, this message translates to:
  /// **'What to do'**
  String get tipsActions;

  /// No description provided for @tipsMissing.
  ///
  /// In en, this message translates to:
  /// **'This tip is not available.'**
  String get tipsMissing;

  /// No description provided for @tipsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No security tips are published yet.'**
  String get tipsEmpty;

  /// No description provided for @tipsError.
  ///
  /// In en, this message translates to:
  /// **'The tips service could not be reached.'**
  String get tipsError;

  /// No description provided for @tipsOffline.
  ///
  /// In en, this message translates to:
  /// **'Connect to the server to load published tips. Local samples are shown in preview mode.'**
  String get tipsOffline;

  /// No description provided for @tipEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Be Careful with Emails'**
  String get tipEmailTitle;

  /// No description provided for @tipEmailBody.
  ///
  /// In en, this message translates to:
  /// **'Avoid clicking suspicious links or\nopening unknown attachments.'**
  String get tipEmailBody;

  /// No description provided for @tipEmailDetail.
  ///
  /// In en, this message translates to:
  /// **'A message can use a familiar company name and still be fake. Look at the full sender address before you trust it, and leave any file you were not expecting unopened.'**
  String get tipEmailDetail;

  /// No description provided for @tipEmailActions.
  ///
  /// In en, this message translates to:
  /// **'Check the full sender address.\nDo not open unexpected attachments.\nNever send a password or a one-time code.'**
  String get tipEmailActions;

  /// No description provided for @tipLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Check Links Before Clicking'**
  String get tipLinkTitle;

  /// No description provided for @tipLinkBody.
  ///
  /// In en, this message translates to:
  /// **'Verify the link and make sure it\'s from\na trusted source.'**
  String get tipLinkBody;

  /// No description provided for @tipLinkDetail.
  ///
  /// In en, this message translates to:
  /// **'A link can hide a different website behind a short or familiar-looking address. Read the full address before you open it, especially in a message you did not expect.'**
  String get tipLinkDetail;

  /// No description provided for @tipLinkActions.
  ///
  /// In en, this message translates to:
  /// **'Read the full address before you tap.\nPrefer the site you already know how to open.\nLeave the page if it asks for a password unexpectedly.'**
  String get tipLinkActions;

  /// No description provided for @tipPrivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep Your Information Private'**
  String get tipPrivateTitle;

  /// No description provided for @tipPrivateBody.
  ///
  /// In en, this message translates to:
  /// **'Don\'t share personal or sensitive\ninformation online.'**
  String get tipPrivateBody;

  /// No description provided for @tipPrivateDetail.
  ///
  /// In en, this message translates to:
  /// **'Passwords, codes, identity numbers, and card details do not belong in a chat, an email, or a form you did not open yourself.'**
  String get tipPrivateDetail;

  /// No description provided for @tipPrivateActions.
  ///
  /// In en, this message translates to:
  /// **'Do not send passwords or one-time codes.\nKeep identity and card numbers off public posts.\nUse a unique password for important accounts.'**
  String get tipPrivateActions;

  /// No description provided for @tipDownloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Download from Trusted Sources'**
  String get tipDownloadTitle;

  /// No description provided for @tipDownloadBody.
  ///
  /// In en, this message translates to:
  /// **'Only download files from reliable websites\nand avoid unknown sources.'**
  String get tipDownloadBody;

  /// No description provided for @tipDownloadDetail.
  ///
  /// In en, this message translates to:
  /// **'Files from an unknown page or an unexpected message can carry harmful software. Use the official store or the organization\'s own website.'**
  String get tipDownloadDetail;

  /// No description provided for @tipDownloadActions.
  ///
  /// In en, this message translates to:
  /// **'Use the official app store when one exists.\nDo not install a file sent by someone you do not know.\nClose the page if the download starts on its own.'**
  String get tipDownloadActions;

  /// No description provided for @tipUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep Your Devices Updated'**
  String get tipUpdateTitle;

  /// No description provided for @tipUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'Update your system and apps to fix\nsecurity issues.'**
  String get tipUpdateBody;

  /// No description provided for @tipUpdateDetail.
  ///
  /// In en, this message translates to:
  /// **'Updates close known holes in the system and in apps. Install them from the device settings or the official store, not from a link in a message.'**
  String get tipUpdateDetail;

  /// No description provided for @tipUpdateActions.
  ///
  /// In en, this message translates to:
  /// **'Turn on updates for the system and important apps.\nInstall updates from the official store.\nIgnore update files sent by email.'**
  String get tipUpdateActions;

  /// No description provided for @tipWhatsappTitle.
  ///
  /// In en, this message translates to:
  /// **'Watch for Fake WhatsApp Codes'**
  String get tipWhatsappTitle;

  /// No description provided for @tipWhatsappBody.
  ///
  /// In en, this message translates to:
  /// **'A real service will not rush you for a\npassword or a 6-digit code.'**
  String get tipWhatsappBody;

  /// No description provided for @tipWhatsappDetail.
  ///
  /// In en, this message translates to:
  /// **'Scammers copy familiar names and ask you to tap a link or share a code. Cyber Sense only sends a code after you request it in the app.'**
  String get tipWhatsappDetail;

  /// No description provided for @tipWhatsappActions.
  ///
  /// In en, this message translates to:
  /// **'Never share a one-time code from a chat.\nIgnore urgent login or money requests.\nOpen the app yourself instead of tapping a message link.'**
  String get tipWhatsappActions;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// No description provided for @reportsOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get reportsOverview;

  /// No description provided for @reportsLinksTab.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get reportsLinksTab;

  /// No description provided for @reportsEmailsTab.
  ///
  /// In en, this message translates to:
  /// **'Emails'**
  String get reportsEmailsTab;

  /// No description provided for @reportsTrend.
  ///
  /// In en, this message translates to:
  /// **'Risk Trend'**
  String get reportsTrend;

  /// No description provided for @reportsSummary.
  ///
  /// In en, this message translates to:
  /// **'Security Summary'**
  String get reportsSummary;

  /// No description provided for @reportsLast7.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get reportsLast7;

  /// No description provided for @reportsLast30.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get reportsLast30;

  /// No description provided for @reportsAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get reportsAllTime;

  /// No description provided for @reportsTotal.
  ///
  /// In en, this message translates to:
  /// **'Total Scans'**
  String get reportsTotal;

  /// No description provided for @reportsSafe.
  ///
  /// In en, this message translates to:
  /// **'Safe'**
  String get reportsSafe;

  /// No description provided for @reportsThreats.
  ///
  /// In en, this message translates to:
  /// **'Threats'**
  String get reportsThreats;

  /// No description provided for @reportsEmailScans.
  ///
  /// In en, this message translates to:
  /// **'Email Scans'**
  String get reportsEmailScans;

  /// No description provided for @reportsByType.
  ///
  /// In en, this message translates to:
  /// **'Threats by Type'**
  String get reportsByType;

  /// No description provided for @reportsPhishingLinks.
  ///
  /// In en, this message translates to:
  /// **'Phishing Links'**
  String get reportsPhishingLinks;

  /// No description provided for @reportsMaliciousDomains.
  ///
  /// In en, this message translates to:
  /// **'Malicious Domains'**
  String get reportsMaliciousDomains;

  /// No description provided for @reportsSuspiciousEmails.
  ///
  /// In en, this message translates to:
  /// **'Suspicious Emails'**
  String get reportsSuspiciousEmails;

  /// No description provided for @reportsRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent Reports'**
  String get reportsRecent;

  /// No description provided for @reportsViewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get reportsViewAll;

  /// No description provided for @reportsKindLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get reportsKindLink;

  /// No description provided for @reportsKindEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get reportsKindEmail;

  /// No description provided for @reportsChipSafe.
  ///
  /// In en, this message translates to:
  /// **'Safe'**
  String get reportsChipSafe;

  /// No description provided for @reportsChipPhishing.
  ///
  /// In en, this message translates to:
  /// **'Phishing'**
  String get reportsChipPhishing;

  /// No description provided for @reportsChipUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get reportsChipUnknown;

  /// No description provided for @reportsChipBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get reportsChipBlocked;

  /// No description provided for @reportsToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get reportsToday;

  /// No description provided for @reportsYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get reportsYesterday;

  /// No description provided for @reportsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No checks in this period.'**
  String get reportsEmpty;

  /// No description provided for @reportsTrendEmpty.
  ///
  /// In en, this message translates to:
  /// **'Not enough checks to show a trend.'**
  String get reportsTrendEmpty;

  /// No description provided for @gmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Gmail'**
  String get gmailTitle;

  /// No description provided for @gmailIntro.
  ///
  /// In en, this message translates to:
  /// **'Before connecting, Cyber Sense will request read-only Gmail access only. It never asks for your Google password and cannot send, delete, or change mail.'**
  String get gmailIntro;

  /// No description provided for @gmailConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect Gmail Securely'**
  String get gmailConnect;

  /// No description provided for @gmailDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect Gmail'**
  String get gmailDisconnect;

  /// No description provided for @gmailDisconnectConfirm.
  ///
  /// In en, this message translates to:
  /// **'This removes the saved Gmail permission and scan summaries from Cyber Sense.'**
  String get gmailDisconnectConfirm;

  /// No description provided for @gmailConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get gmailConnected;

  /// No description provided for @gmailDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get gmailDisconnected;

  /// No description provided for @gmailReadonly.
  ///
  /// In en, this message translates to:
  /// **'Read-only Gmail permission'**
  String get gmailReadonly;

  /// No description provided for @gmailPermissionOff.
  ///
  /// In en, this message translates to:
  /// **'Gmail is not connected'**
  String get gmailPermissionOff;

  /// No description provided for @gmailExpired.
  ///
  /// In en, this message translates to:
  /// **'The access token needs a refresh on the next scan.'**
  String get gmailExpired;

  /// No description provided for @gmailSynced.
  ///
  /// In en, this message translates to:
  /// **'Last sync'**
  String get gmailSynced;

  /// No description provided for @gmailScan.
  ///
  /// In en, this message translates to:
  /// **'Scan recent messages'**
  String get gmailScan;

  /// No description provided for @gmailTotal.
  ///
  /// In en, this message translates to:
  /// **'Scanned'**
  String get gmailTotal;

  /// No description provided for @gmailSafe.
  ///
  /// In en, this message translates to:
  /// **'Safe'**
  String get gmailSafe;

  /// No description provided for @gmailSuspicious.
  ///
  /// In en, this message translates to:
  /// **'Suspicious'**
  String get gmailSuspicious;

  /// No description provided for @gmailMalicious.
  ///
  /// In en, this message translates to:
  /// **'Malicious'**
  String get gmailMalicious;

  /// No description provided for @gmailUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get gmailUnknown;

  /// No description provided for @gmailEmpty.
  ///
  /// In en, this message translates to:
  /// **'No scanned messages yet. A message that is not listed has not been scanned.'**
  String get gmailEmpty;

  /// No description provided for @gmailView.
  ///
  /// In en, this message translates to:
  /// **'View analysis'**
  String get gmailView;

  /// No description provided for @gmailHide.
  ///
  /// In en, this message translates to:
  /// **'Hide analysis'**
  String get gmailHide;

  /// No description provided for @gmailOffline.
  ///
  /// In en, this message translates to:
  /// **'Gmail is available when the app is connected to Cyber Sense.'**
  String get gmailOffline;

  /// No description provided for @gmailError.
  ///
  /// In en, this message translates to:
  /// **'Gmail could not be reached. Check the connection and try again.'**
  String get gmailError;
}

class _SDelegate extends LocalizationsDelegate<S> {
  const _SDelegate();

  @override
  Future<S> load(Locale locale) {
    return SynchronousFuture<S>(lookupS(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_SDelegate old) => false;
}

S lookupS(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return SAr();
    case 'en':
      return SEn();
  }

  throw FlutterError(
    'S.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
