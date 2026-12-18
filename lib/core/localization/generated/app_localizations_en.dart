// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SEn extends S {
  SEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Cyber Sense';

  @override
  String get appTagline => 'Think Before You Click';

  @override
  String get onboardingTitle1 => 'Security, with a clear identity';

  @override
  String get onboardingDesc1 =>
      'Cyber Sense is your home for cybersecurity. A focused place to protect access to your digital life.';

  @override
  String get onboardingTitle2 => 'Accounts you can trust';

  @override
  String get onboardingDesc2 =>
      'Sign in with your email, then confirm with a WhatsApp code. Sessions stay under your control.';

  @override
  String get onboardingTitle3 => 'Ready for what comes next';

  @override
  String get onboardingDesc3 =>
      'User and admin access are already in place, so future security tools can be added without rebuilding the app.';

  @override
  String get next => 'Next';

  @override
  String get skip => 'Skip';

  @override
  String get getStarted => 'Get Started';

  @override
  String get back => 'Back';

  @override
  String get welcomeTitle => 'Welcome to Cyber Sense';

  @override
  String get welcomeSubtitle =>
      'Secure accounts, clear roles, and a foundation ready to grow.';

  @override
  String get login => 'Login';

  @override
  String get createAccount => 'Create Account';

  @override
  String get email => 'Email address';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get fullName => 'Full name';

  @override
  String get firstName => 'First name';

  @override
  String get lastName => 'Last name';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get rememberMe => 'Remember me';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get loginButton => 'Sign in';

  @override
  String get signUpButton => 'Create account';

  @override
  String get alreadyHaveAccount => 'Already have an account?';

  @override
  String get dontHaveAccount => 'Not registered yet?';

  @override
  String get signInHere => 'Sign in';

  @override
  String get signUpHere => 'Sign up';

  @override
  String get loginHeading => 'Welcome to Cyber Sense';

  @override
  String get loginSubtitle =>
      'Sign in to scan suspicious links\nand phishing emails.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get createAccountSubtitle =>
      'Tell us who you are. We will verify the WhatsApp number before opening the account.';

  @override
  String get whatsappOtpNote =>
      'A 6-digit code will be sent to this WhatsApp number.';

  @override
  String get passwordRules =>
      'Use 9 to 16 characters, with upper and lower case, a number, and an allowed symbol.';

  @override
  String get passwordRuleLength => 'Between 9–16 characters';

  @override
  String get passwordRuleUpper => 'Uppercase characters (A-Z)';

  @override
  String get passwordRuleLower => 'Lowercase characters (a-z)';

  @override
  String get passwordRuleNumber => 'Numbers (0-9)';

  @override
  String get passwordRuleSpecial =>
      'Allowed special characters (~ * ! @ # \$ % _ + ? . : ; and curly braces)';

  @override
  String get passwordWeak => 'Weak';

  @override
  String get passwordMedium => 'Medium';

  @override
  String get passwordStrong => 'Strong';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get country => 'Country';

  @override
  String get searchCountry => 'Search country';

  @override
  String get otpVerification => 'Verification code';

  @override
  String get otpSentTo => 'We sent a verification code to your WhatsApp';

  @override
  String otpSentToNumber(String phoneNumber) {
    return 'Code sent to $phoneNumber';
  }

  @override
  String get enterOtp => 'Enter the 6-digit code';

  @override
  String get verifyOtp => 'Verify';

  @override
  String get resendOtp => 'Resend code';

  @override
  String resendOtpIn(int seconds) {
    return 'Resend code in ${seconds}s';
  }

  @override
  String get otpVerified => 'Verification successful';

  @override
  String get otpFailed => 'That code is not correct';

  @override
  String get otpExpired => 'This code has expired';

  @override
  String get resetStepExpired =>
      'This reset step has expired. Request a new code.';

  @override
  String get resetAlreadyUsed =>
      'This password was already updated. Sign in with the new password.';

  @override
  String otpExpiresIn(int seconds) {
    return 'Code expires in ${seconds}s';
  }

  @override
  String otpLockoutLeft(int seconds) {
    return 'Verification is paused for ${seconds}s';
  }

  @override
  String otpResendsLeft(int count) {
    return '$count resends remaining';
  }

  @override
  String get otpResendLimit => 'Resend limit reached. Try again later.';

  @override
  String get didntGetCode => 'Didn\'t get the code?';

  @override
  String get otpWhatsappTitle => 'WhatsApp OTP Verification';

  @override
  String get otpWhatsappBody =>
      'We have sent a 6-digit code to your WhatsApp number.';

  @override
  String get resendShort => 'Resend';

  @override
  String get changeNumber => 'Change Number';

  @override
  String attemptsLeft(int count) {
    return '$count attempts left';
  }

  @override
  String devOtpHint(String code) {
    return 'Development code: $code';
  }

  @override
  String get otpDoNotShare =>
      'Do not share your OTP with anyone. We will never ask you for it.';

  @override
  String get codeResent => 'A new code has been sent';

  @override
  String get forgotPasswordTitle => 'Reset password';

  @override
  String get forgotPasswordDesc =>
      'Enter the WhatsApp number on your account. We will send a reset code.';

  @override
  String get sendResetCode => 'Send reset code';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmNewPassword => 'Confirm new password';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get passwordResetSuccess => 'Password updated. You can sign in now.';

  @override
  String get createNewPassword => 'Choose a new password';

  @override
  String get backToLogin => 'Back to login';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get activity => 'Activity';

  @override
  String get usersShort => 'Users';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String welcomeBackUser(String name) {
    return 'Welcome back, $name';
  }

  @override
  String get userSubtitle =>
      'Check a suspicious link or email before you act on it.';

  @override
  String get adminSubtitle => 'Workspace overview for accounts and access.';

  @override
  String get adminWelcomeLine => 'Welcome back,';

  @override
  String get adminManageHint =>
      'Create and manage security news and tips for users.';

  @override
  String get adminStatTotalBody => 'All registered users in Cyber Sense.';

  @override
  String get adminStatActiveBody =>
      'Active accounts that can access the system.';

  @override
  String get adminStatBannedBody =>
      'Blocked accounts due to policy violations.';

  @override
  String get adminStatInactiveBody => 'Accounts that are currently inactive.';

  @override
  String get adminContentTitle => 'News & tips';

  @override
  String get adminContentSubtitle =>
      'Publish security tips and administrator news for the app.';

  @override
  String get adminContentOpen => 'Manage news & tips';

  @override
  String get adminContentTipsTab => 'Tips';

  @override
  String get adminContentNewsTab => 'News';

  @override
  String get adminContentAddTip => 'Add tip';

  @override
  String get adminContentEditTip => 'Edit tip';

  @override
  String get adminContentAddNews => 'Add news';

  @override
  String get adminContentEditNews => 'Edit news';

  @override
  String get adminContentDeleteTip => 'Delete this tip?';

  @override
  String get adminContentDeleteNews => 'Delete this news item?';

  @override
  String get adminContentDeleteAction => 'Delete';

  @override
  String get adminContentDefaultTip =>
      'This default tip is shown until you publish your own. Use Add or Edit to publish one you can delete.';

  @override
  String get adminContentTitleField => 'Title';

  @override
  String get adminContentBodyField => 'Body';

  @override
  String get adminContentLanguageField => 'Language';

  @override
  String get adminContentSaved => 'Saved.';

  @override
  String get adminContentDeleted => 'Deleted.';

  @override
  String get totalUsers => 'Total accounts';

  @override
  String get activeUsers => 'Active';

  @override
  String get bannedUsers => 'Banned';

  @override
  String get inactiveUsers => 'Inactive';

  @override
  String get recentUsers => 'Recent accounts';

  @override
  String get viewAll => 'View all';

  @override
  String get upcomingTools => 'Security tools';

  @override
  String get upcomingToolsBody =>
      'These checks stay on this device. They look for warning signs and do not open the link.';

  @override
  String get threatAnalysis => 'Threat analysis';

  @override
  String get emailScanner => 'Email scanner';

  @override
  String get urlChecker => 'Link checker';

  @override
  String get securityReports => 'Security reports';

  @override
  String get comingSoon => 'Soon';

  @override
  String get featureComingSoon => 'This area is reserved for a future release.';

  @override
  String get scanLinkHint => 'Paste a web address';

  @override
  String get scanEmailHint => 'Paste the message text';

  @override
  String get scanThreatHint => 'A summary of checks on this device';

  @override
  String get scanReportsHint => 'Results you saved on this device';

  @override
  String get scanLinkField => 'https://example.com';

  @override
  String get scanEmailField => 'Enter an email address...';

  @override
  String get scanAction => 'Check';

  @override
  String get scanDisclaimer =>
      'This checks for warning signs. A link check opens the page. It does not prove a message is safe.';

  @override
  String get scanLinkDisclaimer =>
      'A link check opens the page and reviews the response, then sends the address to VirusTotal and Google Safe Browsing and the domain name to WHOIS. A clear result is not a guarantee.';

  @override
  String get scanCheckedLinks => 'Links';

  @override
  String get scanCheckedEmails => 'Emails';

  @override
  String get scanHighRisk => 'High risk';

  @override
  String get scanNoReports => 'No checks yet. Start with a link or an email.';

  @override
  String get scanLevelLow => 'Low risk';

  @override
  String get scanLevelCaution => 'Be careful';

  @override
  String get scanLevelHigh => 'High risk';

  @override
  String get scanLevelLowBody => 'No common warning signs were found.';

  @override
  String get scanLevelCautionBody =>
      'A few warning signs were found. Do not enter passwords or codes.';

  @override
  String get scanLevelHighBody =>
      'Several warning signs were found. Do not open it or reply.';

  @override
  String get scanLevelUnknownBody =>
      'No local warning signs were found, and no outside check confirmed this. That does not mean it is safe.';

  @override
  String get scanVerdictSafe => 'Safe';

  @override
  String get scanVerdictCaution => 'Suspicious';

  @override
  String get scanVerdictDanger => 'Phishing';

  @override
  String get scanVerdictUnknown => 'Unknown';

  @override
  String get scanVerdictBlocked => 'Blocked — Private/Internal Address';

  @override
  String get scanVerdictBlockedBody =>
      'This request was blocked by SSRF protection because the address is private or internal. It was not confirmed as phishing.';

  @override
  String get scanAnalysisBlocked =>
      'Blocked before scanning. The address was not sent to threat intelligence.';

  @override
  String get scanAdviceBlocked =>
      'Do not open this address. This result is a security block, not a phishing detection.';

  @override
  String get scanVerdictSafeBody =>
      'No known threat was found. This is not a guarantee.';

  @override
  String get scanVerdictCautionBody =>
      'Some warning signs were found. Do not enter passwords or codes.';

  @override
  String get scanVerdictDangerBody =>
      'This looks dangerous. Do not open it or reply.';

  @override
  String get scanVerdictUnknownBody =>
      'This check did not reach a clear result. That does not mean it is safe.';

  @override
  String scanScoreValue(Object score) {
    return 'Risk score $score / 100';
  }

  @override
  String get scanScoreHint =>
      'A lower score means lower risk. 0–24 is Safe, 25–59 is Suspicious, and 60–100 is Phishing.';

  @override
  String get scanSectionThreatIntel => 'Threat intelligence';

  @override
  String get scanSectionDomain => 'Domain information';

  @override
  String get scanSectionAi => 'AI assessment';

  @override
  String get scanSectionOther => 'Other checks';

  @override
  String get scanAnalysisStatusLabel => 'Analysis status';

  @override
  String get scanAnalysisComplete => 'Complete';

  @override
  String get scanAnalysisPartial => 'Incomplete — some sources did not answer';

  @override
  String get scanAnalysisFailed => 'Failed — no usable evidence';

  @override
  String get scanAnalysisUnknown => 'Unknown';

  @override
  String get scanNotAGuarantee =>
      'These results support your decision. They are not a guarantee that a URL or message is safe.';

  @override
  String get providerNoDetectionCaveat =>
      'No match is not a guarantee of safety.';

  @override
  String get providerExplanationLabel => 'Explanation';

  @override
  String get providerIndicatorsLabel => 'Indicators';

  @override
  String get providerRecommendedActionLabel => 'Recommended action';

  @override
  String get scanScoreUnavailable => 'Risk score unavailable';

  @override
  String get scanConfidenceHigh => 'High confidence';

  @override
  String get scanConfidenceMedium => 'Medium confidence';

  @override
  String get scanConfidenceLow => 'Low confidence';

  @override
  String get scanConfidenceNone => 'No confidence';

  @override
  String providerPhishingProbability(Object value) {
    return 'Phishing probability $value';
  }

  @override
  String get scanReadMore => 'Read more';

  @override
  String get scanReadLess => 'Show less';

  @override
  String get scanAdviceLabel => 'Advice';

  @override
  String get scanAdviceSafe =>
      'Still check who sent it before you open it or enter any information.';

  @override
  String get scanAdviceCaution =>
      'Do not open this address or enter a password or code.';

  @override
  String get scanAdviceDanger =>
      'Do not open this address, do not reply, and do not enter any information.';

  @override
  String get scanAdviceUnknown =>
      'This check is incomplete. Do not treat the address as safe.';

  @override
  String get scanBlockPrompt => 'Do you want to block this address?';

  @override
  String get scanBlockAction => 'Block';

  @override
  String get scanDontBlockAction => 'Don\'t block';

  @override
  String get scanBlockedDone =>
      'Blocked. It will be marked if you check it again.';

  @override
  String get scanNotBlockedDone => 'Not blocked. Still do not open it.';

  @override
  String get scanProvidersUnavailable =>
      'VirusTotal, Safe Browsing, WHOIS, and the local AI model are not configured, so they were not used.';

  @override
  String get findingSafeBrowsingMalware =>
      'Google Safe Browsing matched this address as malware.';

  @override
  String get findingSafeBrowsingSocial =>
      'Google Safe Browsing matched this address as social engineering.';

  @override
  String get findingSafeBrowsingUnwanted =>
      'Google Safe Browsing matched this address as unwanted software.';

  @override
  String get findingSafeBrowsingHarmful =>
      'Google Safe Browsing matched this address as a potentially harmful application.';

  @override
  String get findingVirusTotalMalicious =>
      'VirusTotal engines marked this address as malicious.';

  @override
  String get findingVirusTotalSuspicious =>
      'VirusTotal engines marked this address as suspicious.';

  @override
  String get providerVirusTotal => 'VirusTotal';

  @override
  String get providerSafeBrowsing => 'Google Safe Browsing';

  @override
  String get providerWhois => 'WHOIS';

  @override
  String get providerLocalModel => 'Local model';

  @override
  String get providerPage => 'Page';

  @override
  String get providerStatusOpened => 'Opened';

  @override
  String providerHttpStatus(Object code) {
    return 'HTTP $code';
  }

  @override
  String get providerPasswordForm => 'The page asks for a password.';

  @override
  String get providerStatusUnavailable => 'Not configured';

  @override
  String get providerStatusError => 'Lookup failed';

  @override
  String get providerStatusNoDetection => 'No known threat';

  @override
  String get providerStatusMalicious => 'Threat matched';

  @override
  String get providerStatusSuspicious => 'Suspicious';

  @override
  String get providerStatusSkipped => 'Not applicable';

  @override
  String get providerStatusPending => 'Still analyzing';

  @override
  String get providerStatusOk => 'Record found';

  @override
  String providerEngines(
    Object harmless,
    Object malicious,
    Object suspicious,
    Object undetected,
  ) {
    return 'Malicious $malicious, suspicious $suspicious, harmless $harmless, undetected $undetected';
  }

  @override
  String providerRegistrar(Object name) {
    return 'Registrar: $name';
  }

  @override
  String providerRegistered(Object date) {
    return 'Registered $date';
  }

  @override
  String providerExpires(Object date) {
    return 'Expires $date';
  }

  @override
  String providerAge(Object days) {
    return 'Age $days days';
  }

  @override
  String riskScoreLabel(Object score) {
    return 'Risk score $score / 100';
  }

  @override
  String get findingInvalidLink => 'This does not look like a web address.';

  @override
  String get findingBlockedTarget =>
      'This address points to a private or internal target and was not opened.';

  @override
  String get findingNotHttps =>
      'The address does not use a secure https connection.';

  @override
  String get findingIpHost =>
      'The address uses a numeric host instead of a site name.';

  @override
  String get findingUserInfo =>
      'The address hides extra text before the site name.';

  @override
  String get findingPunycode =>
      'The site name uses encoded characters that can imitate another name.';

  @override
  String get findingLongUrl => 'The address is unusually long.';

  @override
  String get findingManySubdomains => 'The site name has many extra parts.';

  @override
  String get findingShortener =>
      'This is a shortened link, so the destination is hidden.';

  @override
  String get findingSuspiciousWords =>
      'The address contains words often used to imitate a sign-in page.';

  @override
  String get findingBrandMismatch =>
      'The address mentions a known brand but is not that brand\'s site.';

  @override
  String get findingHiddenDestination =>
      'The address hides a different destination inside its parameters.';

  @override
  String get findingEmailUrgency =>
      'The message pushes you to act immediately.';

  @override
  String get findingEmailCredentials =>
      'The message asks for a password, code, or card number.';

  @override
  String get findingEmailThreat =>
      'The message threatens to close or block an account.';

  @override
  String get findingEmailLink =>
      'The message contains a link with its own warning signs.';

  @override
  String get accountOverview => 'Account';

  @override
  String get mockModeBanner =>
      'Preview mode. Accounts stay on this device until you connect the API.';

  @override
  String get userManagement => 'User management';

  @override
  String get searchUsers => 'Search by name, email, or phone';

  @override
  String get allUsers => 'All';

  @override
  String get activeStatus => 'Active';

  @override
  String get bannedStatus => 'Banned';

  @override
  String get inactiveStatus => 'Inactive';

  @override
  String get pendingStatus => 'Pending';

  @override
  String get editUser => 'Account details';

  @override
  String get banUser => 'Ban';

  @override
  String get unbanUser => 'Remove ban';

  @override
  String get deleteUser => 'Disable account';

  @override
  String get eraseUser => 'Erase account';

  @override
  String get activateUser => 'Activate';

  @override
  String get deactivateUser => 'Deactivate';

  @override
  String get confirmBan =>
      'Ban this account? Sign-in stops. Account data is kept.';

  @override
  String get confirmUnban =>
      'Remove the ban and allow this account to sign in?';

  @override
  String get confirmDelete =>
      'Disable this account (soft delete)? The person cannot sign in. Gmail, scans, and OTP history are kept. This is not permanent erasure.';

  @override
  String get confirmEraseUser =>
      'Permanently erase this account? Scans and Gmail data for this user are removed, identity fields are anonymized, and this cannot be undone from the app.';

  @override
  String get confirmDeactivate =>
      'Deactivate this account? Sign-in stops. Data is kept.';

  @override
  String get confirmActivate => 'Activate this account?';

  @override
  String get userUpdated => 'Account updated';

  @override
  String get userBanned => 'Account banned';

  @override
  String get userUnbanned => 'Ban removed';

  @override
  String get userDeleted => 'Account disabled';

  @override
  String get userErased => 'Account erased';

  @override
  String get userActivated => 'Account activated';

  @override
  String get userDeactivated => 'Account deactivated';

  @override
  String get roleUpdated => 'Role updated';

  @override
  String get changeRole => 'Role';

  @override
  String get cannotChangeSelf => 'You cannot change your own access.';

  @override
  String get noUsersFound => 'No accounts match this search';

  @override
  String get you => 'You';

  @override
  String get actions => 'Access';

  @override
  String get details => 'Details';

  @override
  String get joined => 'Joined';

  @override
  String get profile => 'Profile';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get changePassword => 'Change password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get passwordChanged => 'Password changed';

  @override
  String get role => 'Role';

  @override
  String get roleUser => 'User';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get memberSince => 'Member since';

  @override
  String get accountStatus => 'Status';

  @override
  String get personalInformation => 'Personal information';

  @override
  String get securitySettings => 'Password';

  @override
  String get verified => 'Verified';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'English';

  @override
  String get theme => 'Appearance';

  @override
  String get darkMode => 'Dark';

  @override
  String get lightMode => 'Light';

  @override
  String get systemMode => 'System';

  @override
  String get accountSettings => 'Account';

  @override
  String get security => 'Security';

  @override
  String get biometricLogin => 'Biometric Login';

  @override
  String get enableBiometricLogin => 'Enable Biometric Login';

  @override
  String get disableBiometricLogin => 'Disable Biometric Login';

  @override
  String get biometricEnabled => 'Biometric login enabled successfully.';

  @override
  String get biometricDisabled => 'Biometric login disabled.';

  @override
  String get biometricFailed =>
      'Biometric authentication failed. Please try again.';

  @override
  String get biometricUnavailable =>
      'Biometric authentication is not available on this device.';

  @override
  String get biometricCancelled => 'Authentication was cancelled.';

  @override
  String get biometricNotEnrolled =>
      'No fingerprint or Face ID is enrolled on this device.';

  @override
  String get biometricLockout =>
      'Too many biometric attempts. Use your password to sign in.';

  @override
  String get biometricEnrollmentChanged =>
      'Biometric enrollment changed. Sign in with your password, then turn biometric login on again.';

  @override
  String get sessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get signInWithFace => 'Sign in with Face ID';

  @override
  String get signInWithFingerprint => 'Sign in with fingerprint';

  @override
  String get orDivider => 'or';

  @override
  String get useFingerprint => 'Use Fingerprint';

  @override
  String get useFaceId => 'Use Face ID';

  @override
  String get biometricStatusOn => 'Biometric login is on.';

  @override
  String get biometricStatusOff => 'Biometric login is off.';

  @override
  String get biometricTurnOnFirst =>
      'Biometric login is off. Sign in with your password, then turn it on in Settings.';

  @override
  String get biometricPromptEnable =>
      'Authenticate to enable biometric login for Cyber Sense';

  @override
  String get biometricPromptDisable =>
      'Authenticate to turn off biometric login';

  @override
  String get biometricPromptSignIn => 'Authenticate to sign in to Cyber Sense';

  @override
  String get about => 'About';

  @override
  String get privacyPolicy => 'Privacy';

  @override
  String get termsOfService => 'Terms';

  @override
  String get logout => 'Log out';

  @override
  String get logoutConfirm => 'Log out of Cyber Sense on this device?';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get ok => 'OK';

  @override
  String get error => 'Something went wrong';

  @override
  String get success => 'Done';

  @override
  String get loading => 'Loading';

  @override
  String get retry => 'Try again';

  @override
  String get noData => 'Nothing here yet';

  @override
  String get save => 'Save';

  @override
  String get refresh => 'Refresh';

  @override
  String get appearance => 'Appearance';

  @override
  String get preferences => 'Preferences';

  @override
  String get selectLanguage => 'Language';

  @override
  String get selectTheme => 'Theme';

  @override
  String get version => 'Version';

  @override
  String get aboutBody =>
      'Cyber Sense is a cybersecurity application foundation: accounts, verification, sessions, and roles. Security tools can be added later without replacing this structure.';

  @override
  String get privacyBody =>
      'Passwords are stored only as Argon2 hashes on the server. Verification codes are stored as hashes and expire after a short time. This device keeps session tokens in secure storage when you choose Remember me.';

  @override
  String get termsBody =>
      'Use the account issued to you. Admins manage access for the workspace. Do not share verification codes.';

  @override
  String get loginActivity => 'Login activity';

  @override
  String get activityHint => 'Recent sign-in attempts for your account.';

  @override
  String get adminActivityHint =>
      'Recent sign-in attempts across the workspace.';

  @override
  String get loginTime => 'Time';

  @override
  String get device => 'Device';

  @override
  String get ipAddress => 'IP address';

  @override
  String get status => 'Status';

  @override
  String get loginSuccess => 'Success';

  @override
  String get loginFailed => 'Failed';

  @override
  String get noActivity => 'No sign-in activity yet';

  @override
  String get reason => 'Reason';

  @override
  String get unknownDevice => 'Unknown device';

  @override
  String get sessionManagement => 'Sessions';

  @override
  String get sessionsHint => 'Devices that can still refresh this account.';

  @override
  String get activeSessions => 'Active sessions';

  @override
  String get endSession => 'End session';

  @override
  String get endAllSessions => 'End all sessions';

  @override
  String get currentSession => 'This device';

  @override
  String get confirmEndSession => 'End this session?';

  @override
  String get confirmEndAllSessions => 'End every session, including this one?';

  @override
  String get sessionEnded => 'Session ended';

  @override
  String get allSessionsEnded => 'All sessions ended';

  @override
  String get noSessions => 'No active sessions';

  @override
  String get lastActive => 'Last active';

  @override
  String get started => 'Started';

  @override
  String get validationRequired => 'This field is required';

  @override
  String get validationEmail => 'Enter a valid email address';

  @override
  String get validationPassword => 'Use 9 to 16 characters';

  @override
  String get validationPasswordMatch => 'Passwords do not match';

  @override
  String get validationPhone => 'Enter a valid phone number';

  @override
  String get validationOmanPhone => 'Enter 8 digits starting with 7 or 9';

  @override
  String get validationOmanStart => 'Phone number must start with 7 or 9';

  @override
  String get validationName => 'Enter your name';

  @override
  String get validationOtp => 'Enter all 6 digits';

  @override
  String get validationPasswordStrength =>
      'Use 9–16 characters with upper and lower case, a number, and an allowed symbol';

  @override
  String get invalidCredentials => 'Email or password is incorrect';

  @override
  String get accountLocked =>
      'Your account is temporarily locked due to multiple failed login attempts. Please try again later.';

  @override
  String get accountLockedOneMinute =>
      'Your account is temporarily locked due to multiple failed login attempts. Please try again later. Time remaining: 1 minute.';

  @override
  String accountLockedRemaining(int minutes) {
    return 'Your account is temporarily locked due to multiple failed login attempts. Please try again later. Time remaining: $minutes minutes.';
  }

  @override
  String get accountBanned => 'This account is banned';

  @override
  String get accountInactive => 'This account is inactive';

  @override
  String get tooManyAttempts => 'Too many attempts. Request a new code.';

  @override
  String get otpLocked =>
      'Too many incorrect codes. Verification is paused for 15 minutes.';

  @override
  String get resendTooSoon => 'Please wait before requesting another code';

  @override
  String get phoneNotFound => 'No account uses this WhatsApp number';

  @override
  String get emailInUse => 'An account with this email already exists';

  @override
  String get phoneInUse => 'An account with this phone number already exists';

  @override
  String get otpSendFailed => 'The code could not be sent. Try again.';

  @override
  String get forbidden => 'You do not have access to this action';

  @override
  String get networkError => 'Network error. Check your connection.';

  @override
  String get serverError => 'The server could not complete this request.';

  @override
  String get unauthorizedError => 'Your session has ended. Sign in again.';

  @override
  String get unknownError => 'Something unexpected happened';

  @override
  String get homeHello => 'Hello 👋';

  @override
  String homeHelloName(String name) {
    return 'Hello, $name 👋';
  }

  @override
  String get homeStay => 'Stay informed. Stay secure.';

  @override
  String get homeBannerTitle => 'Together for a Safer\nDigital World';

  @override
  String get homeBannerBody =>
      'Your digital safety starts\nwith one smart check.';

  @override
  String get homeServices => 'Our Services';

  @override
  String get homeEmailTitle => 'Email Security';

  @override
  String get homeEmailBody => 'Analyze suspicious\nemails.';

  @override
  String get homeLinkTitle => 'Link Security';

  @override
  String get homeLinkBody => 'Check links and URLs\nfor threats.';

  @override
  String get homeTipsTitle => 'Security Tips';

  @override
  String get homeTipsBody => 'Learn how to spot\nphishing and stay safe.';

  @override
  String get homeNewsTitle => 'Security News';

  @override
  String get homeNewsBody =>
      'Stay updated with the\nlatest cybersecurity news.';

  @override
  String get tipSender =>
      'Look at the sender address before you trust a message.';

  @override
  String get tipUnexpectedLink =>
      'Do not open a link that asks you to sign in from an unexpected message.';

  @override
  String get tipNoPassword =>
      'A real bank or service will not ask for your password over WhatsApp.';

  @override
  String get tipUrgency =>
      'Urgency is a common phishing trick. Pause before you tap.';

  @override
  String get newsBrand => 'Phishing messages often copy a familiar brand name.';

  @override
  String get newsShortLink => 'Short links can hide the real website address.';

  @override
  String get newsSecondCheck =>
      'Turn on a second sign-in check for important accounts.';

  @override
  String get newsReviewActivity =>
      'Review recent sign-in activity if a message feels wrong.';

  @override
  String get navHome => 'Home';

  @override
  String get navScan => 'Scan';

  @override
  String get navReports => 'Reports';

  @override
  String get navTips => 'Tips';

  @override
  String get navNews => 'News';

  @override
  String get navAccount => 'Account';

  @override
  String get homeMenuSettings => 'Settings';

  @override
  String get homeMenuActivity => 'Login activity';

  @override
  String get privacyScreenTitle => 'Privacy Policy';

  @override
  String get privacyIntro =>
      'We value your privacy. This policy explains how Cyber Sense collects, uses, and protects your information when you use our application.';

  @override
  String get privacyCollectTitle => '1. Information We Collect';

  @override
  String get privacyCollectBody =>
      'For account registration, we collect your name, email address, and phone number.\n\nWhen you submit an email or link for scanning, we process its content to perform the security check. We do not store the submitted email content.\n\nWe only store scan results and related findings needed to display your reports.';

  @override
  String get privacyEmailTitle => '2. Email Scanning';

  @override
  String get privacyEmailBody =>
      'Email content is analysed using the Qwen AI model running locally within our system. The email content is not shared with external AI services.';

  @override
  String get privacyLinkTitle => '3. Link Scanning';

  @override
  String get privacyLinkBody =>
      'When you submit a link, Cyber Sense checks it using VirusTotal and Google Safe Browsing to identify websites that may be unsafe or harmful.\n\nWe also use WHOIS to retrieve information about the website\'s domain, such as its registration date and registrar details.\n\nThe submitted link and domain information are used to perform the checks and generate your scan results.';

  @override
  String get privacyUseTitle => '4. How We Use Your Information';

  @override
  String get privacyUseBody =>
      'We use your information to:\n\nCreate and manage user accounts.\n\nSend WhatsApp verification codes.\n\nAnalyse submitted emails and check links.\n\nDisplay scan results and reports.\n\nMaintain and improve the application\'s functionality.';

  @override
  String get privacyRetentionTitle => '5. Data Retention';

  @override
  String get privacyRetentionBody =>
      'Email content is not saved in our database after analysis.\n\nOnly scan results and related findings are saved and displayed on the Report page in the application and in the Admin Panel.';

  @override
  String get privacyShareTitle => '6. Data Sharing';

  @override
  String get privacyShareBody =>
      'We do not sell your personal information.\nEmail Analysis: Email content is analysed locally using Qwen AI. Email content is not shared with external threat intelligence services.\nThreat Intelligence: URLs extracted from submitted emails are checked using VirusTotal and Google Safe Browsing to identify potentially harmful or unsafe websites.\nWHOIS Lookup: WHOIS is used to retrieve domain registration information, such as domain registration dates and registrar details.\nData Privacy: Only the URLs required for threat intelligence checks are shared with the respective external services. Email content and attachments are not shared with these services.';

  @override
  String get privacyRightsTitle => '7. Your Rights';

  @override
  String get privacyRightsBody =>
      'You have the right to:\n\nView and update your account information.\n\nView your scan reports.\n\nRequest deletion of your account and associated information.';

  @override
  String get privacyContactTitle => '8. Contact Us';

  @override
  String get privacyContactBody =>
      'If you have any questions or concerns about this Privacy Policy, please contact us:';

  @override
  String get privacyContactEmailLabel => 'Email';

  @override
  String get continueAsGuest => 'Continue as Guest';

  @override
  String get guestHello => 'You are browsing as a guest';

  @override
  String get guestBody =>
      'Scans from this visit stay with this session and are deleted when you leave or after 24 hours.';

  @override
  String get guestCreateAccount => 'Create an account';

  @override
  String get guestTransferTitle => 'Keep these scans?';

  @override
  String get guestTransferBody =>
      'Move the reports from this guest visit to the new account. If you skip this, they stay only until the guest session expires.';

  @override
  String get guestTransferYes => 'Move reports';

  @override
  String get guestTransferNo => 'Skip';

  @override
  String get deleteAccount => 'Erase account';

  @override
  String get deleteAccountConfirm =>
      'This permanently erases your account: scan reports and Gmail connection data for you are removed, and identity fields are anonymized. This cannot be undone.';

  @override
  String get consentRequired => 'Accept the privacy policy before continuing.';

  @override
  String get guestExpired => 'This guest visit has ended.';

  @override
  String get privacyAgree => 'I have read and agree to the Privacy Policy.';

  @override
  String get privacyAccept => 'Accept';

  @override
  String get privacyDecline => 'Decline';

  @override
  String get privacyMessageTitle => 'Privacy Message';

  @override
  String get privacyMessageBody1 =>
      'Cyber Sense helps you check email addresses and links to make sure they are safe and not harmful.';

  @override
  String get privacyMessageBody2 =>
      'By using Cyber Sense, you agree to let the app check the email addresses and links you submit.';

  @override
  String get privacyMessageReadMore => 'Read more';

  @override
  String get privacyMessageAgree =>
      'I have read and agree to the Privacy Message.';

  @override
  String get privacyNoticeTitle => 'Privacy Notice';

  @override
  String get privacyNoticeCollect =>
      'CyberSense collects your account information and checks the emails and links you submit to help identify online threats.';

  @override
  String get privacyNoticeAnalysis =>
      'Email content is analysed using the Qwen AI model to check whether an email is real or trying to trick you. Links and website addresses are checked using VirusTotal and Google Safe Browsing to identify harmful or unsafe websites. WHOIS is also used to retrieve domain registration information, such as the domain\'s registration date and details.';

  @override
  String get privacyNoticeRetention =>
      'Your email content is not saved after the analysis is complete. Your scan results are displayed on the Report page, where you can view the results of your scan directly in the application.';

  @override
  String get privacyNoticePurpose =>
      'Your information is used to provide the scanning service and display your results.';

  @override
  String get privacyNoticeDetails =>
      'For more information about how your data is handled and your privacy rights, please read our ';

  @override
  String get privacyNoticePolicy => 'Privacy Policy';

  @override
  String get privacyNoticeContact => 'Contact';

  @override
  String get scanEmailTitle => 'Scan Email';

  @override
  String get scanEmailIntro =>
      'Check an email for phishing, malware,\nor other threats.';

  @override
  String get scanEmailLabel => 'Email Address';

  @override
  String get scanEmailAction => 'Scan Email';

  @override
  String get scanEmailInfo =>
      'We\'ll analyze the email for suspicious signs\nand potential threats.';

  @override
  String get scanEmailRequired => 'Enter an email address.';

  @override
  String get scanEmailInvalid => 'Enter a valid email address.';

  @override
  String get newsScreenTitle => 'News';

  @override
  String get newsScreenIntro =>
      'Latest cybersecurity news and\nupdates from trusted sources.';

  @override
  String get newsLatest => 'Latest News';

  @override
  String get newsViewAll => 'View All';

  @override
  String get newsAllTitle => 'All news';

  @override
  String get newsCategory => 'Cybersecurity';

  @override
  String get newsSampleBanner =>
      'Sample article for this screen. It is not a verified news report.';

  @override
  String get newsMissing => 'This article is not available.';

  @override
  String get newsSourceAdmin => 'Admin';

  @override
  String get newsSourceExternal => 'External';

  @override
  String get intelTabNews => 'News';

  @override
  String get intelTabVulns => 'Vulnerabilities';

  @override
  String get intelStatsArticles => 'Articles';

  @override
  String get intelStatsCyber => 'Cybersecurity';

  @override
  String get intelStatsTech => 'Technology';

  @override
  String get intelStatsCves => 'CVEs';

  @override
  String get intelStatsKev => 'Known exploited';

  @override
  String get intelFilterAll => 'All';

  @override
  String get intelFilterCyber => 'Cybersecurity';

  @override
  String get intelFilterTech => 'Technology';

  @override
  String get intelFilterAi => 'AI';

  @override
  String get intelFilterMalware => 'Malware';

  @override
  String get intelFilterRansomware => 'Ransomware';

  @override
  String get intelFilterPhishing => 'Phishing';

  @override
  String get intelFilterVulns => 'Vulnerabilities';

  @override
  String get intelFilterArabic => 'Arabic';

  @override
  String get intelFilterEnglish => 'English';

  @override
  String get intelSearch => 'Search';

  @override
  String get intelEmpty => 'No items from the connected sources yet.';

  @override
  String get intelError => 'The news service could not be reached.';

  @override
  String get intelOffline =>
      'Connect to the server to load news. Sample articles are not shown here.';

  @override
  String get intelExternal =>
      'This item comes from an outside source, not from Cyber Sense.';

  @override
  String get intelReadMore => 'Read more';

  @override
  String get intelLanguageAr => 'Arabic';

  @override
  String get intelLanguageEn => 'English';

  @override
  String get intelEpssNote =>
      'EPSS is an exploitation probability. It is not proof of an attack.';

  @override
  String get intelKevYes => 'Known exploited';

  @override
  String get intelKevNo => 'Not in the KEV catalog';

  @override
  String get intelSortNewest => 'Newest';

  @override
  String get intelSortOldest => 'Oldest';

  @override
  String get intelRefresh => 'Refresh';

  @override
  String get intelPrevious => 'Previous';

  @override
  String get intelNext => 'Next';

  @override
  String get intelCvss => 'CVSS';

  @override
  String get intelEpss => 'EPSS';

  @override
  String get catRansomware => 'Ransomware';

  @override
  String get catZeroDay => 'Zero-day';

  @override
  String get catPhishing => 'Phishing';

  @override
  String get catMalware => 'Malware';

  @override
  String get catBreach => 'Data breach';

  @override
  String get catVuln => 'Vulnerability';

  @override
  String get catAttack => 'Cyber attack';

  @override
  String get catAi => 'Artificial intelligence';

  @override
  String get catPrivacy => 'Privacy';

  @override
  String get catNetwork => 'Networking';

  @override
  String get catSoftware => 'Software';

  @override
  String get catCyber => 'Cybersecurity';

  @override
  String get catTech => 'Technology';

  @override
  String get newsPhishingTitle =>
      'Rising Phishing Attacks\nTarget Online Accounts';

  @override
  String get newsPhishingSource => 'Cybersecurity News';

  @override
  String get newsPhishingDate => 'Jan 25, 2025';

  @override
  String get newsPhishingBody =>
      'Phishing messages try to look like a bank, a shop, or a company you already know. Check the sender, look at the address before you tap, and never send a password or a one-time code.';

  @override
  String get newsUpdateTitle =>
      'Major Security Update\nReleased to Fix Vulnerabilities';

  @override
  String get newsUpdateSource => 'Tech Security';

  @override
  String get newsUpdateDate => 'Jan 22, 2025';

  @override
  String get newsUpdateBody =>
      'Install updates from the official store or the vendor’s own site. Updates close known holes in apps and devices. Skip files sent by email or by someone you do not know.';

  @override
  String get newsMalwareTitle => 'New Malware Campaign\nSpreads via Email';

  @override
  String get newsMalwareSource => 'Security Today';

  @override
  String get newsMalwareDate => 'Jan 20, 2025';

  @override
  String get newsMalwareBody =>
      'Unexpected attachments and links are a common way harmful files travel. Do not open a file you were not expecting, even if the message uses a familiar name.';

  @override
  String get newsCloudTitle => 'Cloud Security Risks on\nthe Rise';

  @override
  String get newsCloudSource => 'IT News';

  @override
  String get newsCloudDate => 'Jan 18, 2025';

  @override
  String get newsCloudBody =>
      'Cloud accounts hold mail, files, and photos. Use a unique password and turn on two-step sign-in. Review recent sign-in activity if something looks unfamiliar.';

  @override
  String get tipsScreenTitle => 'Tips';

  @override
  String get tipsBadge => 'Essential cybersecurity tips';

  @override
  String get tipsActions => 'What to do';

  @override
  String get tipsMissing => 'This tip is not available.';

  @override
  String get tipsEmpty => 'No security tips are published yet.';

  @override
  String get tipsError => 'The tips service could not be reached.';

  @override
  String get tipsOffline =>
      'Connect to the server to load published tips. Local samples are shown in preview mode.';

  @override
  String get tipEmailTitle => 'Be Careful with Emails';

  @override
  String get tipEmailBody =>
      'Avoid clicking suspicious links or\nopening unknown attachments.';

  @override
  String get tipEmailDetail =>
      'A message can use a familiar company name and still be fake. Look at the full sender address before you trust it, and leave any file you were not expecting unopened.';

  @override
  String get tipEmailActions =>
      'Check the full sender address.\nDo not open unexpected attachments.\nNever send a password or a one-time code.';

  @override
  String get tipLinkTitle => 'Check Links Before Clicking';

  @override
  String get tipLinkBody =>
      'Verify the link and make sure it\'s from\na trusted source.';

  @override
  String get tipLinkDetail =>
      'A link can hide a different website behind a short or familiar-looking address. Read the full address before you open it, especially in a message you did not expect.';

  @override
  String get tipLinkActions =>
      'Read the full address before you tap.\nPrefer the site you already know how to open.\nLeave the page if it asks for a password unexpectedly.';

  @override
  String get tipPrivateTitle => 'Keep Your Information Private';

  @override
  String get tipPrivateBody =>
      'Don\'t share personal or sensitive\ninformation online.';

  @override
  String get tipPrivateDetail =>
      'Passwords, codes, identity numbers, and card details do not belong in a chat, an email, or a form you did not open yourself.';

  @override
  String get tipPrivateActions =>
      'Do not send passwords or one-time codes.\nKeep identity and card numbers off public posts.\nUse a unique password for important accounts.';

  @override
  String get tipDownloadTitle => 'Download from Trusted Sources';

  @override
  String get tipDownloadBody =>
      'Only download files from reliable websites\nand avoid unknown sources.';

  @override
  String get tipDownloadDetail =>
      'Files from an unknown page or an unexpected message can carry harmful software. Use the official store or the organization\'s own website.';

  @override
  String get tipDownloadActions =>
      'Use the official app store when one exists.\nDo not install a file sent by someone you do not know.\nClose the page if the download starts on its own.';

  @override
  String get tipUpdateTitle => 'Keep Your Devices Updated';

  @override
  String get tipUpdateBody =>
      'Update your system and apps to fix\nsecurity issues.';

  @override
  String get tipUpdateDetail =>
      'Updates close known holes in the system and in apps. Install them from the device settings or the official store, not from a link in a message.';

  @override
  String get tipUpdateActions =>
      'Turn on updates for the system and important apps.\nInstall updates from the official store.\nIgnore update files sent by email.';

  @override
  String get tipWhatsappTitle => 'Watch for Fake WhatsApp Codes';

  @override
  String get tipWhatsappBody =>
      'A real service will not rush you for a\npassword or a 6-digit code.';

  @override
  String get tipWhatsappDetail =>
      'Scammers copy familiar names and ask you to tap a link or share a code. Cyber Sense only sends a code after you request it in the app.';

  @override
  String get tipWhatsappActions =>
      'Never share a one-time code from a chat.\nIgnore urgent login or money requests.\nOpen the app yourself instead of tapping a message link.';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get reportsOverview => 'Overview';

  @override
  String get reportsLinksTab => 'Links';

  @override
  String get reportsEmailsTab => 'Emails';

  @override
  String get reportsTrend => 'Risk Trend';

  @override
  String get reportsSummary => 'Security Summary';

  @override
  String get reportsLast7 => 'Last 7 days';

  @override
  String get reportsLast30 => 'Last 30 days';

  @override
  String get reportsAllTime => 'All time';

  @override
  String get reportsTotal => 'Total Scans';

  @override
  String get reportsSafe => 'Safe';

  @override
  String get reportsThreats => 'Threats';

  @override
  String get reportsEmailScans => 'Email Scans';

  @override
  String get reportsByType => 'Threats by Type';

  @override
  String get reportsPhishingLinks => 'Phishing Links';

  @override
  String get reportsMaliciousDomains => 'Malicious Domains';

  @override
  String get reportsSuspiciousEmails => 'Suspicious Emails';

  @override
  String get reportsRecent => 'Recent Reports';

  @override
  String get reportsViewAll => 'View All';

  @override
  String get reportsKindLink => 'Link';

  @override
  String get reportsKindEmail => 'Email';

  @override
  String get reportsChipSafe => 'Safe';

  @override
  String get reportsChipPhishing => 'Phishing';

  @override
  String get reportsChipUnknown => 'Unknown';

  @override
  String get reportsChipBlocked => 'Blocked';

  @override
  String get reportsToday => 'Today';

  @override
  String get reportsYesterday => 'Yesterday';

  @override
  String get reportsEmpty => 'No checks in this period.';

  @override
  String get reportsTrendEmpty => 'Not enough checks to show a trend.';

  @override
  String get gmailTitle => 'Gmail';

  @override
  String get gmailIntro =>
      'Before connecting, Cyber Sense will request read-only Gmail access only. It never asks for your Google password and cannot send, delete, or change mail.';

  @override
  String get gmailConnect => 'Connect Gmail Securely';

  @override
  String get gmailDisconnect => 'Disconnect Gmail';

  @override
  String get gmailDisconnectConfirm =>
      'This removes the saved Gmail permission and scan summaries from Cyber Sense.';

  @override
  String get gmailConnected => 'Connected';

  @override
  String get gmailDisconnected => 'Disconnected';

  @override
  String get gmailReadonly => 'Read-only Gmail permission';

  @override
  String get gmailPermissionOff => 'Gmail is not connected';

  @override
  String get gmailExpired =>
      'The access token needs a refresh on the next scan.';

  @override
  String get gmailSynced => 'Last sync';

  @override
  String get gmailScan => 'Scan recent messages';

  @override
  String get gmailTotal => 'Scanned';

  @override
  String get gmailSafe => 'Safe';

  @override
  String get gmailSuspicious => 'Suspicious';

  @override
  String get gmailMalicious => 'Malicious';

  @override
  String get gmailUnknown => 'Unknown';

  @override
  String get gmailEmpty =>
      'No scanned messages yet. A message that is not listed has not been scanned.';

  @override
  String get gmailView => 'View analysis';

  @override
  String get gmailHide => 'Hide analysis';

  @override
  String get gmailOffline =>
      'Gmail is available when the app is connected to Cyber Sense.';

  @override
  String get gmailError =>
      'Gmail could not be reached. Check the connection and try again.';
}
