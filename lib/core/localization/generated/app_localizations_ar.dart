// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class SAr extends S {
  SAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'سايبر سينس';

  @override
  String get appTagline => 'فكّر قبل أن تنقر';

  @override
  String get onboardingTitle1 => 'أمن سيبراني بهوية واضحة';

  @override
  String get onboardingDesc1 =>
      'سايبر سينس هو مساحتك في الأمن السيبراني. مكان مركز لحماية الوصول إلى حياتك الرقمية.';

  @override
  String get onboardingTitle2 => 'حسابات يمكن الوثوق بها';

  @override
  String get onboardingDesc2 =>
      'سجّل الدخول بالبريد، ثم أكّد الرمز عبر واتساب. تبقى الجلسات تحت إدارتك.';

  @override
  String get onboardingTitle3 => 'جاهز لما يأتي لاحقًا';

  @override
  String get onboardingDesc3 =>
      'صلاحيات المستخدم والمسؤول جاهزة، ويمكن إضافة أدوات الأمن لاحقًا دون إعادة بناء التطبيق.';

  @override
  String get next => 'التالي';

  @override
  String get skip => 'تخطي';

  @override
  String get getStarted => 'ابدأ الآن';

  @override
  String get back => 'رجوع';

  @override
  String get welcomeTitle => 'مرحبًا بك في سايبر سينس';

  @override
  String get welcomeSubtitle =>
      'حسابات آمنة، وصلاحيات واضحة، وأساس جاهز للتوسع.';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get firstName => 'الاسم الأول';

  @override
  String get lastName => 'اسم العائلة';

  @override
  String get phoneNumber => 'رقم الهاتف';

  @override
  String get rememberMe => 'تذكرني';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get loginButton => 'تسجيل الدخول';

  @override
  String get signUpButton => 'إنشاء الحساب';

  @override
  String get alreadyHaveAccount => 'لديك حساب بالفعل؟';

  @override
  String get dontHaveAccount => 'لست مسجلاً بعد؟';

  @override
  String get signInHere => 'سجّل الدخول';

  @override
  String get signUpHere => 'سجّل';

  @override
  String get loginHeading => 'مرحبًا بك في سايبر سينس';

  @override
  String get loginSubtitle =>
      'سجّل الدخول لفحص الروابط المشبوهة ورسائل التصيّد.';

  @override
  String get continueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get createAccountSubtitle =>
      'عرّفنا بك. سنتحقق من رقم واتساب قبل فتح الحساب.';

  @override
  String get whatsappOtpNote => 'سيصلك رمز من 6 أرقام على رقم واتساب هذا.';

  @override
  String get passwordRules =>
      'استخدم من 9 إلى 16 حرفًا، مع حرف كبير وصغير ورقم ورمز مسموح.';

  @override
  String get passwordRuleLength => 'بين 9 و16 حرفًا';

  @override
  String get passwordRuleUpper => 'حرف إنجليزي كبير (A-Z)';

  @override
  String get passwordRuleLower => 'حرف إنجليزي صغير (a-z)';

  @override
  String get passwordRuleNumber => 'رقم (0-9)';

  @override
  String get passwordRuleSpecial =>
      'رمز مسموح (~ * ! @ # \$ % _ + ? . : ; والأقواس المعقوفة)';

  @override
  String get passwordWeak => 'ضعيف';

  @override
  String get passwordMedium => 'متوسط';

  @override
  String get passwordStrong => 'قوي';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get country => 'الدولة';

  @override
  String get searchCountry => 'ابحث عن الدولة';

  @override
  String get otpVerification => 'رمز التحقق';

  @override
  String get otpSentTo => 'أرسلنا رمز التحقق إلى واتساب';

  @override
  String otpSentToNumber(String phoneNumber) {
    return 'أُرسل الرمز إلى $phoneNumber';
  }

  @override
  String get enterOtp => 'أدخل الرمز المكوّن من 6 أرقام';

  @override
  String get verifyOtp => 'تحقق';

  @override
  String get resendOtp => 'إعادة إرسال الرمز';

  @override
  String resendOtpIn(int seconds) {
    return 'إعادة الإرسال خلال $seconds ث';
  }

  @override
  String get otpVerified => 'تم التحقق بنجاح';

  @override
  String get otpFailed => 'الرمز غير صحيح';

  @override
  String get otpExpired => 'انتهت صلاحية الرمز';

  @override
  String get resetStepExpired =>
      'انتهت خطوة تعيين كلمة المرور. اطلب رمزاً جديداً.';

  @override
  String get resetAlreadyUsed =>
      'تم تحديث كلمة المرور. سجّل الدخول بكلمة المرور الجديدة.';

  @override
  String otpExpiresIn(int seconds) {
    return 'ينتهي الرمز خلال $seconds ث';
  }

  @override
  String otpLockoutLeft(int seconds) {
    return 'التحقق متوقف لمدة $seconds ث';
  }

  @override
  String otpResendsLeft(int count) {
    return 'إعادات الإرسال المتبقية: $count';
  }

  @override
  String get otpResendLimit => 'بلغت حد إعادة الإرسال. حاول لاحقًا.';

  @override
  String get didntGetCode => 'لم يصلك الرمز؟';

  @override
  String get otpWhatsappTitle => 'التحقق برمز واتساب';

  @override
  String get otpWhatsappBody => 'أرسلنا رمزاً من 6 أرقام إلى رقم واتساب.';

  @override
  String get resendShort => 'إعادة الإرسال';

  @override
  String get changeNumber => 'تغيير الرقم';

  @override
  String attemptsLeft(int count) {
    return 'المحاولات المتبقية: $count';
  }

  @override
  String devOtpHint(String code) {
    return 'رمز التطوير: $code';
  }

  @override
  String get otpDoNotShare => 'لا تشارك رمز OTP مع أي شخص. لن نطلبه منك أبدًا.';

  @override
  String get codeResent => 'أُرسل رمز جديد';

  @override
  String get forgotPasswordTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get forgotPasswordDesc =>
      'أدخل رقم واتساب المسجّل في حسابك لنرسل رمز الاستعادة.';

  @override
  String get sendResetCode => 'إرسال رمز الاستعادة';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get confirmNewPassword => 'تأكيد كلمة المرور الجديدة';

  @override
  String get resetPassword => 'تحديث كلمة المرور';

  @override
  String get passwordResetSuccess =>
      'تم تحديث كلمة المرور. يمكنك تسجيل الدخول الآن.';

  @override
  String get createNewPassword => 'اختر كلمة مرور جديدة';

  @override
  String get backToLogin => 'العودة لتسجيل الدخول';

  @override
  String get dashboard => 'لوحة التحكم';

  @override
  String get activity => 'النشاط';

  @override
  String get usersShort => 'المستخدمون';

  @override
  String get welcomeBack => 'مرحبًا بعودتك';

  @override
  String welcomeBackUser(String name) {
    return 'مرحبًا بعودتك، $name';
  }

  @override
  String get userSubtitle =>
      'افحص الرابط أو الرسالة المشبوهة قبل أن تتعامل معها.';

  @override
  String get adminSubtitle => 'نظرة على الحسابات والصلاحيات في مساحة العمل.';

  @override
  String get adminWelcomeLine => 'مرحبًا بعودتك،';

  @override
  String get adminManageHint => 'أنشئ وأدر أخبار الأمن والنصائح للمستخدمين.';

  @override
  String get adminStatTotalBody => 'كل المستخدمين المسجّلين في Cyber Sense.';

  @override
  String get adminStatActiveBody =>
      'الحسابات النشطة التي يمكنها الدخول إلى النظام.';

  @override
  String get adminStatBannedBody => 'حسابات محظورة بسبب مخالفة السياسات.';

  @override
  String get adminStatInactiveBody => 'حسابات غير نشطة حاليًا.';

  @override
  String get adminContentTitle => 'الأخبار والنصائح';

  @override
  String get adminContentSubtitle =>
      'انشر نصائح أمنية وأخبار المشرف في التطبيق.';

  @override
  String get adminContentOpen => 'إدارة الأخبار والنصائح';

  @override
  String get adminContentTipsTab => 'نصائح';

  @override
  String get adminContentNewsTab => 'أخبار';

  @override
  String get adminContentAddTip => 'إضافة نصيحة';

  @override
  String get adminContentEditTip => 'تعديل النصيحة';

  @override
  String get adminContentAddNews => 'إضافة خبر';

  @override
  String get adminContentEditNews => 'تعديل الخبر';

  @override
  String get adminContentDeleteTip => 'حذف هذه النصيحة؟';

  @override
  String get adminContentDeleteNews => 'حذف هذا الخبر؟';

  @override
  String get adminContentDeleteAction => 'حذف';

  @override
  String get adminContentDefaultTip =>
      'هذه نصيحة افتراضية تظهر حتى تنشر نصيحتك. استخدم إضافة أو تعديل لتنشر نصيحة يمكنك حذفها.';

  @override
  String get adminContentTitleField => 'العنوان';

  @override
  String get adminContentBodyField => 'المحتوى';

  @override
  String get adminContentLanguageField => 'اللغة';

  @override
  String get adminContentSaved => 'تم الحفظ.';

  @override
  String get adminContentDeleted => 'تم الحذف.';

  @override
  String get totalUsers => 'إجمالي الحسابات';

  @override
  String get activeUsers => 'نشط';

  @override
  String get bannedUsers => 'محظور';

  @override
  String get inactiveUsers => 'غير نشط';

  @override
  String get recentUsers => 'أحدث الحسابات';

  @override
  String get viewAll => 'عرض الكل';

  @override
  String get upcomingTools => 'أدوات الأمن';

  @override
  String get upcomingToolsBody =>
      'يبقى الفحص على هذا الجهاز. يبحث عن علامات التحذير ولا يفتح الرابط.';

  @override
  String get threatAnalysis => 'تحليل التهديدات';

  @override
  String get emailScanner => 'فحص البريد';

  @override
  String get urlChecker => 'فحص الروابط';

  @override
  String get securityReports => 'تقارير الأمن';

  @override
  String get comingSoon => 'قريبًا';

  @override
  String get featureComingSoon => 'هذا الموضع محجوز لإصدار لاحق.';

  @override
  String get scanLinkHint => 'ألصق عنوان الموقع';

  @override
  String get scanEmailHint => 'ألصق نص الرسالة';

  @override
  String get scanThreatHint => 'ملخص الفحوصات على هذا الجهاز';

  @override
  String get scanReportsHint => 'النتائج المحفوظة على هذا الجهاز';

  @override
  String get scanLinkField => 'https://example.com';

  @override
  String get scanEmailField => 'أدخل عنوان البريد...';

  @override
  String get scanAction => 'افحص';

  @override
  String get scanDisclaimer =>
      'يفحص علامات التحذير. فحص الرابط يفتح الصفحة. لا يثبت أن الرسالة آمنة.';

  @override
  String get scanLinkDisclaimer =>
      'فحص الرابط يفتح الصفحة ويراجع الرد، ثم يرسل العنوان إلى VirusTotal وGoogle Safe Browsing واسم النطاق إلى WHOIS. النتيجة النظيفة ليست ضماناً.';

  @override
  String get scanCheckedLinks => 'الروابط';

  @override
  String get scanCheckedEmails => 'الرسائل';

  @override
  String get scanHighRisk => 'خطر مرتفع';

  @override
  String get scanNoReports => 'لا توجد فحوصات بعد. ابدأ برابط أو رسالة.';

  @override
  String get scanLevelLow => 'خطر منخفض';

  @override
  String get scanLevelCaution => 'تأنَّ';

  @override
  String get scanLevelHigh => 'خطر مرتفع';

  @override
  String get scanLevelLowBody => 'لم تظهر علامات تحذير شائعة.';

  @override
  String get scanLevelCautionBody =>
      'ظهرت بعض علامات التحذير. لا تُدخل كلمات المرور أو الرموز.';

  @override
  String get scanLevelHighBody =>
      'ظهرت عدة علامات تحذير. لا تفتح الرابط ولا ترد.';

  @override
  String get scanLevelUnknownBody =>
      'لم تظهر علامات محلية، ولم يؤكد أي فحص خارجي هذا المحتوى. هذا لا يعني أنه آمن.';

  @override
  String get scanVerdictSafe => 'آمن';

  @override
  String get scanVerdictCaution => 'مشتبه';

  @override
  String get scanVerdictDanger => 'تصيّد';

  @override
  String get scanVerdictUnknown => 'غير معروف';

  @override
  String get scanVerdictBlocked => 'محظور — عنوان خاص أو داخلي';

  @override
  String get scanVerdictBlockedBody =>
      'أُوقف هذا الطلب بحماية SSRF لأن العنوان خاص أو داخلي. لم يُؤكد أنه تصيّد.';

  @override
  String get scanAnalysisBlocked =>
      'أُوقف قبل الفحص. لم يُرسل العنوان إلى استخبارات التهديدات.';

  @override
  String get scanAdviceBlocked =>
      'لا تفتح هذا العنوان. هذه النتيجة حظر أمني وليست اكتشاف تصيّد.';

  @override
  String get scanVerdictSafeBody =>
      'لم يُرصد تهديد معروف. هذه النتيجة ليست ضماناً.';

  @override
  String get scanVerdictCautionBody =>
      'ظهرت بعض علامات التحذير. لا تُدخل كلمات المرور أو الرموز.';

  @override
  String get scanVerdictDangerBody => 'هذا يبدو خطيراً. لا تفتحه ولا ترد.';

  @override
  String get scanVerdictUnknownBody =>
      'لم يصل الفحص إلى نتيجة واضحة. هذا لا يعني أنه آمن.';

  @override
  String scanScoreValue(Object score) {
    return 'درجة الخطر $score من 100';
  }

  @override
  String get scanScoreHint =>
      'الرقم الأقل يعني خطراً أقل. 0–24 آمن، 25–59 مشتبه، و60–100 تصيّد.';

  @override
  String get scanSectionThreatIntel => 'استخبارات التهديدات';

  @override
  String get scanSectionDomain => 'معلومات النطاق';

  @override
  String get scanSectionAi => 'تقييم الذكاء الاصطناعي';

  @override
  String get scanSectionOther => 'فحوصات أخرى';

  @override
  String get scanAnalysisStatusLabel => 'حالة التحليل';

  @override
  String get scanAnalysisComplete => 'مكتمل';

  @override
  String get scanAnalysisPartial => 'غير مكتمل — بعض المصادر لم تُجب';

  @override
  String get scanAnalysisFailed => 'فشل — لا أدلة قابلة للاستخدام';

  @override
  String get scanAnalysisUnknown => 'غير معروف';

  @override
  String get scanNotAGuarantee =>
      'هذه النتائج تدعم قرارك. وهي ليست ضماناً بأن الرابط أو الرسالة آمنة.';

  @override
  String get providerNoDetectionCaveat =>
      'عدم العثور على تطابق ليس ضماناً للسلامة.';

  @override
  String get providerExplanationLabel => 'التفسير';

  @override
  String get providerIndicatorsLabel => 'المؤشرات';

  @override
  String get providerRecommendedActionLabel => 'الإجراء الموصى به';

  @override
  String get scanScoreUnavailable => 'درجة الخطر غير متاحة';

  @override
  String get scanConfidenceHigh => 'ثقة عالية';

  @override
  String get scanConfidenceMedium => 'ثقة متوسطة';

  @override
  String get scanConfidenceLow => 'ثقة منخفضة';

  @override
  String get scanConfidenceNone => 'لا توجد ثقة';

  @override
  String providerPhishingProbability(Object value) {
    return 'احتمال التصيّد $value';
  }

  @override
  String get scanReadMore => 'قراءة المزيد';

  @override
  String get scanReadLess => 'إخفاء التفاصيل';

  @override
  String get scanAdviceLabel => 'نصيحة';

  @override
  String get scanAdviceSafe =>
      'مع ذلك تحقق من المرسل قبل أن تفتح الرابط أو تدخل أي معلومات.';

  @override
  String get scanAdviceCaution =>
      'لا تفتح هذا العنوان ولا تدخل كلمة مرور أو رمزاً.';

  @override
  String get scanAdviceDanger =>
      'لا تفتح هذا العنوان، ولا ترد، ولا تدخل أي معلومات.';

  @override
  String get scanAdviceUnknown => 'الفحص غير مكتمل. لا تعتبر العنوان آمناً.';

  @override
  String get scanBlockPrompt => 'هل تريد حظر هذا العنوان؟';

  @override
  String get scanBlockAction => 'حظر';

  @override
  String get scanDontBlockAction => 'عدم الحظر';

  @override
  String get scanBlockedDone => 'تم الحظر. سيظهر ذلك إذا فحصته مرة أخرى.';

  @override
  String get scanNotBlockedDone => 'لم يُحظر. مع ذلك لا تفتحه.';

  @override
  String get scanProvidersUnavailable =>
      'VirusTotal وSafe Browsing وWHOIS ونموذج الذكاء المحلي غير مضبوطة، لذلك لم تُستخدم.';

  @override
  String get findingSafeBrowsingMalware =>
      'صنّف Google Safe Browsing هذا العنوان كبرنامج ضار.';

  @override
  String get findingSafeBrowsingSocial =>
      'صنّف Google Safe Browsing هذا العنوان كهندسة اجتماعية.';

  @override
  String get findingSafeBrowsingUnwanted =>
      'صنّف Google Safe Browsing هذا العنوان كبرنامج غير مرغوب.';

  @override
  String get findingSafeBrowsingHarmful =>
      'صنّف Google Safe Browsing هذا العنوان كتطبيق قد يكون ضاراً.';

  @override
  String get findingVirusTotalMalicious =>
      'صنّفت محركات VirusTotal هذا العنوان كخبيث.';

  @override
  String get findingVirusTotalSuspicious =>
      'صنّفت محركات VirusTotal هذا العنوان كمشتبه به.';

  @override
  String get providerVirusTotal => 'VirusTotal';

  @override
  String get providerSafeBrowsing => 'Google Safe Browsing';

  @override
  String get providerWhois => 'WHOIS';

  @override
  String get providerLocalModel => 'النموذج المحلي';

  @override
  String get providerPage => 'الصفحة';

  @override
  String get providerStatusOpened => 'تم فتحها';

  @override
  String providerHttpStatus(Object code) {
    return 'HTTP $code';
  }

  @override
  String get providerPasswordForm => 'الصفحة تطلب كلمة مرور.';

  @override
  String get providerStatusUnavailable => 'غير مضبوط';

  @override
  String get providerStatusError => 'تعذر الفحص';

  @override
  String get providerStatusNoDetection => 'لا تهديد معروف';

  @override
  String get providerStatusMalicious => 'تم رصد تهديد';

  @override
  String get providerStatusSuspicious => 'مشتبه به';

  @override
  String get providerStatusSkipped => 'غير منطبق';

  @override
  String get providerStatusPending => 'التحليل مستمر';

  @override
  String get providerStatusOk => 'السجل متوفر';

  @override
  String providerEngines(
    Object harmless,
    Object malicious,
    Object suspicious,
    Object undetected,
  ) {
    return 'خبيث $malicious، مشتبه $suspicious، سليم $harmless، غير مكتشف $undetected';
  }

  @override
  String providerRegistrar(Object name) {
    return 'المسجل: $name';
  }

  @override
  String providerRegistered(Object date) {
    return 'تاريخ التسجيل $date';
  }

  @override
  String providerExpires(Object date) {
    return 'ينتهي $date';
  }

  @override
  String providerAge(Object days) {
    return 'عمر النطاق $days يوماً';
  }

  @override
  String riskScoreLabel(Object score) {
    return 'درجة الخطر $score / 100';
  }

  @override
  String get findingInvalidLink => 'هذا لا يبدو عنوان موقع.';

  @override
  String get findingBlockedTarget => 'هذا العنوان داخلي أو خاص، ولم يتم فتحه.';

  @override
  String get findingNotHttps => 'العنوان لا يستخدم اتصالاً آمناً عبر https.';

  @override
  String get findingIpHost => 'العنوان يستخدم أرقاماً بدل اسم الموقع.';

  @override
  String get findingUserInfo => 'العنوان يخفي نصاً إضافياً قبل اسم الموقع.';

  @override
  String get findingPunycode =>
      'اسم الموقع يستخدم حروفاً مرمّزة قد تقلّد اسماً آخر.';

  @override
  String get findingLongUrl => 'العنوان طويل بشكل غير معتاد.';

  @override
  String get findingManySubdomains => 'اسم الموقع فيه أجزاء إضافية كثيرة.';

  @override
  String get findingShortener => 'هذا رابط مختصر، لذلك الوجهة مخفية.';

  @override
  String get findingSuspiciousWords =>
      'العنوان يحتوي كلمات تُستخدم غالباً لتقليد صفحة دخول.';

  @override
  String get findingBrandMismatch =>
      'العنوان يذكر علامة معروفة لكنه ليس موقع تلك العلامة.';

  @override
  String get findingHiddenDestination =>
      'العنوان يخفي وجهة مختلفة داخل معاملاته.';

  @override
  String get findingEmailUrgency => 'الرسالة تدفعك للتصرف فوراً.';

  @override
  String get findingEmailCredentials =>
      'الرسالة تطلب كلمة مرور أو رمزاً أو رقم بطاقة.';

  @override
  String get findingEmailThreat => 'الرسالة تهدد بإغلاق الحساب أو حظره.';

  @override
  String get findingEmailLink => 'الرسالة تحتوي رابطاً عليه علامات تحذير.';

  @override
  String get accountOverview => 'الحساب';

  @override
  String get mockModeBanner =>
      'وضع المعاينة. تبقى الحسابات على هذا الجهاز إلى أن تربط واجهة البرمجة.';

  @override
  String get userManagement => 'إدارة المستخدمين';

  @override
  String get searchUsers => 'ابحث بالاسم أو البريد أو الهاتف';

  @override
  String get allUsers => 'الكل';

  @override
  String get activeStatus => 'نشط';

  @override
  String get bannedStatus => 'محظور';

  @override
  String get inactiveStatus => 'غير نشط';

  @override
  String get pendingStatus => 'معلّق';

  @override
  String get editUser => 'تفاصيل الحساب';

  @override
  String get banUser => 'حظر';

  @override
  String get unbanUser => 'إلغاء الحظر';

  @override
  String get deleteUser => 'تعطيل الحساب';

  @override
  String get eraseUser => 'محو الحساب';

  @override
  String get activateUser => 'تفعيل';

  @override
  String get deactivateUser => 'تعطيل';

  @override
  String get confirmBan =>
      'حظر هذا الحساب؟ يتوقف تسجيل الدخول مع الإبقاء على البيانات.';

  @override
  String get confirmUnban => 'إلغاء الحظر والسماح بتسجيل الدخول؟';

  @override
  String get confirmDelete =>
      'تعطيل هذا الحساب (حذف ناعم)؟ لن يتمكن من الدخول. تبقى بيانات Gmail والمسوح وOTP. هذا ليس محواً نهائياً.';

  @override
  String get confirmEraseUser =>
      'محو هذا الحساب نهائياً؟ تُحذف مسوحه وبيانات Gmail الخاصة به وتُجهَّل حقول الهوية، ولا يمكن التراجع من التطبيق.';

  @override
  String get confirmDeactivate =>
      'تعطيل هذا الحساب؟ يتوقف تسجيل الدخول مع الإبقاء على البيانات.';

  @override
  String get confirmActivate => 'تفعيل هذا الحساب؟';

  @override
  String get userUpdated => 'تم تحديث الحساب';

  @override
  String get userBanned => 'تم حظر الحساب';

  @override
  String get userUnbanned => 'تم إلغاء الحظر';

  @override
  String get userDeleted => 'تم تعطيل الحساب';

  @override
  String get userErased => 'تم محو الحساب';

  @override
  String get userActivated => 'تم تفعيل الحساب';

  @override
  String get userDeactivated => 'تم تعطيل الحساب';

  @override
  String get roleUpdated => 'تم تحديث الدور';

  @override
  String get changeRole => 'الدور';

  @override
  String get cannotChangeSelf => 'لا يمكنك تغيير صلاحيات حسابك.';

  @override
  String get noUsersFound => 'لا توجد حسابات مطابقة';

  @override
  String get you => 'أنت';

  @override
  String get actions => 'الوصول';

  @override
  String get details => 'التفاصيل';

  @override
  String get joined => 'تاريخ الانضمام';

  @override
  String get profile => 'الملف الشخصي';

  @override
  String get editProfile => 'تعديل الملف';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get currentPassword => 'كلمة المرور الحالية';

  @override
  String get saveChanges => 'حفظ التغييرات';

  @override
  String get profileUpdated => 'تم تحديث الملف';

  @override
  String get passwordChanged => 'تم تغيير كلمة المرور';

  @override
  String get role => 'الدور';

  @override
  String get roleUser => 'مستخدم';

  @override
  String get roleAdmin => 'مسؤول';

  @override
  String get memberSince => 'عضو منذ';

  @override
  String get accountStatus => 'الحالة';

  @override
  String get personalInformation => 'البيانات الشخصية';

  @override
  String get securitySettings => 'كلمة المرور';

  @override
  String get verified => 'موثّق';

  @override
  String get settings => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'English';

  @override
  String get theme => 'المظهر';

  @override
  String get darkMode => 'داكن';

  @override
  String get lightMode => 'فاتح';

  @override
  String get systemMode => 'تلقائي';

  @override
  String get accountSettings => 'الحساب';

  @override
  String get security => 'الأمان';

  @override
  String get biometricLogin => 'الدخول بالبصمة';

  @override
  String get enableBiometricLogin => 'تفعيل الدخول بالبصمة';

  @override
  String get disableBiometricLogin => 'إيقاف الدخول بالبصمة';

  @override
  String get biometricEnabled => 'تم تفعيل الدخول بالبصمة بنجاح.';

  @override
  String get biometricDisabled => 'تم إيقاف الدخول بالبصمة.';

  @override
  String get biometricFailed =>
      'فشلت المصادقة البيومترية. يرجى المحاولة مرة أخرى.';

  @override
  String get biometricUnavailable =>
      'المصادقة البيومترية غير متاحة على هذا الجهاز.';

  @override
  String get biometricCancelled => 'تم إلغاء المصادقة.';

  @override
  String get biometricNotEnrolled =>
      'لا توجد بصمة أو Face ID مسجلة على هذا الجهاز.';

  @override
  String get biometricLockout =>
      'محاولات بيومترية كثيرة. سجّل الدخول بكلمة المرور.';

  @override
  String get biometricEnrollmentChanged =>
      'تغيّرت البصمة على الجهاز. سجّل الدخول بكلمة المرور ثم فعّل الميزة من جديد.';

  @override
  String get sessionExpired => 'انتهت جلستك. يرجى تسجيل الدخول مرة أخرى.';

  @override
  String get signInWithFace => 'الدخول بـ Face ID';

  @override
  String get signInWithFingerprint => 'الدخول بالبصمة';

  @override
  String get orDivider => 'أو';

  @override
  String get useFingerprint => 'استخدام البصمة';

  @override
  String get useFaceId => 'استخدام Face ID';

  @override
  String get biometricStatusOn => 'الدخول بالبصمة مفعّل.';

  @override
  String get biometricStatusOff => 'الدخول بالبصمة غير مفعّل.';

  @override
  String get biometricTurnOnFirst =>
      'الدخول بالبصمة غير مفعّل. سجّل الدخول بكلمة المرور، ثم فعّله من الإعدادات.';

  @override
  String get biometricPromptEnable =>
      'صادق لتفعيل الدخول بالبصمة في Cyber Sense';

  @override
  String get biometricPromptDisable => 'صادق لإيقاف الدخول بالبصمة';

  @override
  String get biometricPromptSignIn => 'صادق لتسجيل الدخول إلى Cyber Sense';

  @override
  String get about => 'حول التطبيق';

  @override
  String get privacyPolicy => 'الخصوصية';

  @override
  String get termsOfService => 'الشروط';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get logoutConfirm => 'تسجيل الخروج من سايبر سينس على هذا الجهاز؟';

  @override
  String get cancel => 'إلغاء';

  @override
  String get confirm => 'تأكيد';

  @override
  String get ok => 'حسنًا';

  @override
  String get error => 'حدث خطأ';

  @override
  String get success => 'تم';

  @override
  String get loading => 'جارٍ التحميل';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get noData => 'لا يوجد شيء هنا بعد';

  @override
  String get save => 'حفظ';

  @override
  String get refresh => 'تحديث';

  @override
  String get appearance => 'المظهر';

  @override
  String get preferences => 'التفضيلات';

  @override
  String get selectLanguage => 'اللغة';

  @override
  String get selectTheme => 'المظهر';

  @override
  String get version => 'الإصدار';

  @override
  String get aboutBody =>
      'سايبر سينس أساس لتطبيق أمن سيبراني: حسابات، وتحقق، وجلسات، وصلاحيات. يمكن إضافة أدوات الأمن لاحقًا دون استبدال هذا الهيكل.';

  @override
  String get privacyBody =>
      'تُحفظ كلمات المرور على الخادم بصيغة Argon2 فقط. تُحفظ رموز التحقق كبصمات وتنتهي خلال وقت قصير. يحتفظ هذا الجهاز برموز الجلسة في التخزين الآمن عند اختيار «تذكرني».';

  @override
  String get termsBody =>
      'استخدم الحساب المخصص لك. يدير المسؤولون صلاحيات مساحة العمل. لا تشارك رموز التحقق.';

  @override
  String get loginActivity => 'سجل الدخول';

  @override
  String get activityHint => 'محاولات تسجيل الدخول الأخيرة لحسابك.';

  @override
  String get adminActivityHint =>
      'محاولات تسجيل الدخول الأخيرة في مساحة العمل.';

  @override
  String get loginTime => 'الوقت';

  @override
  String get device => 'الجهاز';

  @override
  String get ipAddress => 'عنوان IP';

  @override
  String get status => 'الحالة';

  @override
  String get loginSuccess => 'ناجحة';

  @override
  String get loginFailed => 'فاشلة';

  @override
  String get noActivity => 'لا يوجد نشاط دخول بعد';

  @override
  String get reason => 'السبب';

  @override
  String get unknownDevice => 'جهاز غير معروف';

  @override
  String get sessionManagement => 'الجلسات';

  @override
  String get sessionsHint => 'الأجهزة التي ما زالت تستطيع تجديد هذا الحساب.';

  @override
  String get activeSessions => 'الجلسات النشطة';

  @override
  String get endSession => 'إنهاء الجلسة';

  @override
  String get endAllSessions => 'إنهاء كل الجلسات';

  @override
  String get currentSession => 'هذا الجهاز';

  @override
  String get confirmEndSession => 'إنهاء هذه الجلسة؟';

  @override
  String get confirmEndAllSessions => 'إنهاء كل الجلسات، بما فيها هذه الجلسة؟';

  @override
  String get sessionEnded => 'تم إنهاء الجلسة';

  @override
  String get allSessionsEnded => 'تم إنهاء كل الجلسات';

  @override
  String get noSessions => 'لا توجد جلسات نشطة';

  @override
  String get lastActive => 'آخر نشاط';

  @override
  String get started => 'بدأت';

  @override
  String get validationRequired => 'هذا الحقل مطلوب';

  @override
  String get validationEmail => 'أدخل بريدًا إلكترونيًا صحيحًا';

  @override
  String get validationPassword => 'استخدم من 9 إلى 16 حرفًا';

  @override
  String get validationPasswordMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get validationPhone => 'أدخل رقم هاتف صحيحًا';

  @override
  String get validationOmanPhone => 'أدخل 8 أرقام تبدأ بـ 7 أو 9';

  @override
  String get validationOmanStart => 'يجب أن يبدأ رقم الهاتف بـ 7 أو 9';

  @override
  String get validationName => 'أدخل اسمك';

  @override
  String get validationOtp => 'أدخل الأرقام الستة';

  @override
  String get validationPasswordStrength =>
      'استخدم 9 إلى 16 حرفًا مع حرف كبير وصغير ورقم ورمز مسموح';

  @override
  String get invalidCredentials => 'البريد أو كلمة المرور غير صحيحة';

  @override
  String get accountLocked =>
      'تم قفل حسابك مؤقتًا بسبب عدة محاولات دخول فاشلة. يرجى المحاولة لاحقًا.';

  @override
  String get accountLockedOneMinute =>
      'تم قفل حسابك مؤقتًا بسبب عدة محاولات دخول فاشلة. يرجى المحاولة لاحقًا. الوقت المتبقي: دقيقة واحدة.';

  @override
  String accountLockedRemaining(int minutes) {
    return 'تم قفل حسابك مؤقتًا بسبب عدة محاولات دخول فاشلة. يرجى المحاولة لاحقًا. الوقت المتبقي: $minutes دقائق.';
  }

  @override
  String get accountBanned => 'هذا الحساب محظور';

  @override
  String get accountInactive => 'هذا الحساب غير نشط';

  @override
  String get tooManyAttempts => 'محاولات كثيرة. اطلب رمزًا جديدًا.';

  @override
  String get otpLocked =>
      'محاولات كثيرة غير صحيحة. التحقق متوقف لمدة 15 دقيقة.';

  @override
  String get resendTooSoon => 'انتظر قليلًا قبل طلب رمز آخر';

  @override
  String get phoneNotFound => 'لا يوجد حساب مرتبط برقم واتساب هذا';

  @override
  String get emailInUse => 'يوجد حساب بهذا البريد بالفعل';

  @override
  String get phoneInUse => 'يوجد حساب بهذا الرقم بالفعل';

  @override
  String get otpSendFailed => 'تعذر إرسال الرمز. حاول مرة أخرى.';

  @override
  String get forbidden => 'ليست لديك صلاحية لهذا الإجراء';

  @override
  String get networkError => 'خطأ في الشبكة. تحقق من الاتصال.';

  @override
  String get serverError => 'تعذر على الخادم إكمال الطلب.';

  @override
  String get unauthorizedError => 'انتهت الجلسة. سجّل الدخول مرة أخرى.';

  @override
  String get unknownError => 'حدث أمر غير متوقع';

  @override
  String get homeHello => 'مرحبًا 👋';

  @override
  String homeHelloName(String name) {
    return 'مرحبًا، $name 👋';
  }

  @override
  String get homeStay => 'ابقَ على اطلاع. ابقَ آمنًا.';

  @override
  String get homeBannerTitle => 'معًا لعالم رقمي\nأكثر أمانًا';

  @override
  String get homeBannerBody => 'سلامتك الرقمية تبدأ\nبفحص ذكي واحد.';

  @override
  String get homeServices => 'خدماتنا';

  @override
  String get homeEmailTitle => 'أمان البريد';

  @override
  String get homeEmailBody => 'افحص الرسائل\nالمشبوهة.';

  @override
  String get homeLinkTitle => 'أمان الروابط';

  @override
  String get homeLinkBody => 'افحص الروابط والعناوين\nبحثًا عن التهديدات.';

  @override
  String get homeTipsTitle => 'نصائح الأمان';

  @override
  String get homeTipsBody => 'تعلّم كيف تكتشف\nالتصيّد وتبقى آمنًا.';

  @override
  String get homeNewsTitle => 'أخبار الأمن';

  @override
  String get homeNewsBody => 'تابع آخر أخبار\nالأمن السيبراني.';

  @override
  String get tipSender => 'تحقق من عنوان المرسِل قبل أن تثق بالرسالة.';

  @override
  String get tipUnexpectedLink =>
      'لا تفتح رابطًا يطلب تسجيل الدخول من رسالة لم تتوقعها.';

  @override
  String get tipNoPassword =>
      'البنك أو الخدمة الحقيقية لن تطلب كلمة مرورك عبر واتساب.';

  @override
  String get tipUrgency =>
      'الاستعجال حيلة شائعة في التصيّد. توقّف قبل أن تضغط.';

  @override
  String get newsBrand => 'رسائل التصيّد كثيرًا ما تقلّد اسم علامة تعرفها.';

  @override
  String get newsShortLink => 'الروابط المختصرة قد تخفي عنوان الموقع الحقيقي.';

  @override
  String get newsSecondCheck => 'فعّل خطوة تحقق ثانية للحسابات المهمة.';

  @override
  String get newsReviewActivity =>
      'راجع نشاط تسجيل الدخول إذا شعرت أن الرسالة غير صحيحة.';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navScan => 'فحص';

  @override
  String get navReports => 'التقارير';

  @override
  String get navTips => 'نصائح';

  @override
  String get navNews => 'الأخبار';

  @override
  String get navAccount => 'الحساب';

  @override
  String get homeMenuSettings => 'الإعدادات';

  @override
  String get homeMenuActivity => 'نشاط الدخول';

  @override
  String get privacyScreenTitle => 'سياسة الخصوصية';

  @override
  String get privacyIntro =>
      'نحن نقدّر خصوصيتك. توضح هذه السياسة كيف تجمع Cyber Sense معلوماتك وتستخدمها وتحميها عند استخدام التطبيق.';

  @override
  String get privacyCollectTitle => '1. المعلومات التي نجمعها';

  @override
  String get privacyCollectBody =>
      'عند تسجيل الحساب نجمع اسمك وبريدك الإلكتروني ورقم هاتفك.\n\nعندما ترسل بريداً أو رابطاً للفحص، نعالج محتواه لإجراء الفحص الأمني. لا نخزّن محتوى البريد المرسل.\n\nنخزّن نتائج الفحص والملاحظات المرتبطة بها فقط لعرض تقاريرك.';

  @override
  String get privacyEmailTitle => '2. فحص البريد';

  @override
  String get privacyEmailBody =>
      'يُحلَّل محتوى البريد باستخدام نموذج Qwen للذكاء الاصطناعي الذي يعمل محلياً داخل نظامنا. لا يُشارك محتوى البريد مع خدمات ذكاء اصطناعي خارجية.';

  @override
  String get privacyLinkTitle => '3. فحص الروابط';

  @override
  String get privacyLinkBody =>
      'عندما ترسل رابطاً، يفحصه Cyber Sense باستخدام VirusTotal وGoogle Safe Browsing للتعرّف على المواقع التي قد تكون غير آمنة أو ضارة.\n\nنستخدم أيضاً WHOIS للحصول على معلومات عن نطاق الموقع، مثل تاريخ التسجيل وبيانات المسجّل.\n\nيُستخدم الرابط المرسل ومعلومات النطاق لإجراء الفحوصات وإنشاء نتائج الفحص.';

  @override
  String get privacyUseTitle => '4. كيف نستخدم معلوماتك';

  @override
  String get privacyUseBody =>
      'نستخدم معلوماتك من أجل:\n\nإنشاء حسابات المستخدمين وإدارتها.\n\nإرسال رموز التحقق عبر واتساب.\n\nتحليل الرسائل المرسلة وفحص الروابط.\n\nعرض نتائج الفحص والتقارير.\n\nالحفاظ على وظائف التطبيق وتحسينها.';

  @override
  String get privacyRetentionTitle => '5. الاحتفاظ بالبيانات';

  @override
  String get privacyRetentionBody =>
      'لا يُحفظ محتوى البريد في قاعدة بياناتنا بعد اكتمال التحليل.\n\nتُحفظ نتائج الفحص والملاحظات المرتبطة بها فقط، وتُعرض في صفحة التقرير داخل التطبيق وفي لوحة الإدارة.';

  @override
  String get privacyShareTitle => '6. مشاركة البيانات';

  @override
  String get privacyShareBody =>
      'لا نبيع معلوماتك الشخصية.\nتحليل البريد: يُحلَّل محتوى البريد محلياً باستخدام Qwen. لا يُشارك محتوى البريد مع خدمات الاستخبارات الخارجية للتهديدات.\nاستخبارات التهديدات: تُفحص عناوين الروابط المستخرجة من الرسائل المرسلة باستخدام VirusTotal وGoogle Safe Browsing للتعرّف على المواقع التي قد تكون ضارة أو غير آمنة.\nاستعلام WHOIS: يُستخدم WHOIS للحصول على معلومات تسجيل النطاق، مثل تواريخ التسجيل وبيانات المسجّل.\nخصوصية البيانات: تُشارك فقط عناوين الروابط اللازمة لفحوصات الاستخبارات مع الخدمات الخارجية المعنية. لا يُشارك محتوى البريد ولا المرفقات مع هذه الخدمات.';

  @override
  String get privacyRightsTitle => '7. حقوقك';

  @override
  String get privacyRightsBody =>
      'لك الحق في:\n\nعرض معلومات حسابك وتحديثها.\n\nعرض تقارير الفحص.\n\nطلب حذف حسابك والمعلومات المرتبطة به.';

  @override
  String get privacyContactTitle => '8. تواصل معنا';

  @override
  String get privacyContactBody =>
      'إذا كانت لديك أي أسئلة أو استفسارات حول سياسة الخصوصية هذه، تواصل معنا:';

  @override
  String get privacyContactEmailLabel => 'البريد الإلكتروني';

  @override
  String get continueAsGuest => 'المتابعة كضيف';

  @override
  String get guestHello => 'تتصفح الآن كضيف';

  @override
  String get guestBody =>
      'فحوصات هذه الزيارة تبقى مع الجلسة وتُحذف عند المغادرة أو بعد 24 ساعة.';

  @override
  String get guestCreateAccount => 'إنشاء حساب';

  @override
  String get guestTransferTitle => 'نقل هذه الفحوصات؟';

  @override
  String get guestTransferBody =>
      'انقل تقارير زيارة الضيف إلى الحساب الجديد. إذا تخطيت ذلك تبقى فقط حتى تنتهي جلسة الضيف.';

  @override
  String get guestTransferYes => 'نقل التقارير';

  @override
  String get guestTransferNo => 'تخطي';

  @override
  String get deleteAccount => 'محو الحساب';

  @override
  String get deleteAccountConfirm =>
      'هذا يمحو حسابك نهائياً: تُزال تقارير الفحص وبيانات ربط Gmail الخاصة بك، وتُجهَّل حقول الهوية. لا يمكن التراجع.';

  @override
  String get consentRequired => 'اقبل سياسة الخصوصية قبل المتابعة.';

  @override
  String get guestExpired => 'انتهت زيارة الضيف.';

  @override
  String get privacyAgree => 'لقد قرأت سياسة الخصوصية وأوافق عليها.';

  @override
  String get privacyAccept => 'قبول';

  @override
  String get privacyDecline => 'رفض';

  @override
  String get privacyMessageTitle => 'رسالة الخصوصية';

  @override
  String get privacyMessageBody1 =>
      'تساعدك Cyber Sense على التحقق من عناوين البريد والروابط للتأكد من أنها آمنة وغير ضارة.';

  @override
  String get privacyMessageBody2 =>
      'باستخدام Cyber Sense، فإنك توافق على السماح للتطبيق بالتحقق من عناوين البريد والروابط التي ترسلها.';

  @override
  String get privacyMessageReadMore => 'اقرأ المزيد';

  @override
  String get privacyMessageAgree => 'لقد قرأت رسالة الخصوصية وأوافق عليها.';

  @override
  String get privacyNoticeTitle => 'إشعار الخصوصية';

  @override
  String get privacyNoticeCollect =>
      'تجمع CyberSense معلومات حسابك وتتحقق من رسائل البريد والروابط التي ترسلها للمساعدة في التعرف على التهديدات عبر الإنترنت.';

  @override
  String get privacyNoticeAnalysis =>
      'يُحلَّل محتوى البريد باستخدام نموذج Qwen للذكاء الاصطناعي للتحقق مما إذا كانت الرسالة حقيقية أو تحاول خداعك. وتُفحص الروابط وعناوين المواقع باستخدام VirusTotal وGoogle Safe Browsing للتعرف على المواقع الضارة أو غير الآمنة. ويُستخدم WHOIS أيضاً لجلب معلومات تسجيل النطاق، مثل تاريخ التسجيل وتفاصيله.';

  @override
  String get privacyNoticeRetention =>
      'لا يُحفظ محتوى بريدك بعد اكتمال التحليل. تظهر نتائج الفحص في صفحة التقارير، حيث يمكنك الاطلاع على نتائج فحصك مباشرة داخل التطبيق.';

  @override
  String get privacyNoticePurpose =>
      'تُستخدم معلوماتك لتقديم خدمة الفحص وعرض نتائجك.';

  @override
  String get privacyNoticeDetails =>
      'لمزيد من المعلومات حول كيفية التعامل مع بياناتك وحقوق الخصوصية، يرجى قراءة ';

  @override
  String get privacyNoticePolicy => 'سياسة الخصوصية';

  @override
  String get privacyNoticeContact => 'التواصل';

  @override
  String get scanEmailTitle => 'فحص البريد';

  @override
  String get scanEmailIntro =>
      'افحص البريد بحثًا عن التصيّد\nأو البرمجيات الخبيثة أو التهديدات الأخرى.';

  @override
  String get scanEmailLabel => 'عنوان البريد';

  @override
  String get scanEmailAction => 'فحص البريد';

  @override
  String get scanEmailInfo =>
      'سنحلّل الرسالة بحثًا عن علامات\nمشبوهة وتهديدات محتملة.';

  @override
  String get scanEmailRequired => 'أدخل عنوان البريد.';

  @override
  String get scanEmailInvalid => 'أدخل عنوان بريد صالحًا.';

  @override
  String get newsScreenTitle => 'الأخبار';

  @override
  String get newsScreenIntro =>
      'أحدث أخبار الأمن السيبراني\nوالتحديثات من مصادر موثوقة.';

  @override
  String get newsLatest => 'أحدث الأخبار';

  @override
  String get newsViewAll => 'عرض الكل';

  @override
  String get newsAllTitle => 'كل الأخبار';

  @override
  String get newsCategory => 'الأمن السيبراني';

  @override
  String get newsSampleBanner =>
      'مقال تجريبي لهذه الشاشة. ليس تقريرًا إخباريًا موثّقًا.';

  @override
  String get newsMissing => 'هذا المقال غير متاح.';

  @override
  String get newsSourceAdmin => 'المشرف';

  @override
  String get newsSourceExternal => 'خارجي';

  @override
  String get intelTabNews => 'الأخبار';

  @override
  String get intelTabVulns => 'الثغرات';

  @override
  String get intelStatsArticles => 'المقالات';

  @override
  String get intelStatsCyber => 'الأمن السيبراني';

  @override
  String get intelStatsTech => 'التقنية';

  @override
  String get intelStatsCves => 'CVE';

  @override
  String get intelStatsKev => 'مستغلة معروفة';

  @override
  String get intelFilterAll => 'الكل';

  @override
  String get intelFilterCyber => 'الأمن السيبراني';

  @override
  String get intelFilterTech => 'التقنية';

  @override
  String get intelFilterAi => 'الذكاء الاصطناعي';

  @override
  String get intelFilterMalware => 'البرمجيات الخبيثة';

  @override
  String get intelFilterRansomware => 'الفدية';

  @override
  String get intelFilterPhishing => 'التصيّد';

  @override
  String get intelFilterVulns => 'الثغرات';

  @override
  String get intelFilterArabic => 'العربية';

  @override
  String get intelFilterEnglish => 'الإنجليزية';

  @override
  String get intelSearch => 'بحث';

  @override
  String get intelEmpty => 'لا توجد عناصر من المصادر المتصلة بعد.';

  @override
  String get intelError => 'تعذر الوصول إلى خدمة الأخبار.';

  @override
  String get intelOffline =>
      'اتصل بالخادم لعرض الأخبار. المقالات التجريبية لا تظهر هنا.';

  @override
  String get intelExternal => 'هذا المحتوى من مصدر خارجي، وليس من Cyber Sense.';

  @override
  String get intelReadMore => 'قراءة المزيد';

  @override
  String get intelLanguageAr => 'العربية';

  @override
  String get intelLanguageEn => 'الإنجليزية';

  @override
  String get intelEpssNote => 'EPSS احتمال استغلال، وليس دليلاً على وقوع هجوم.';

  @override
  String get intelKevYes => 'مستغلة بشكل مؤكد';

  @override
  String get intelKevNo => 'ليست في قائمة KEV';

  @override
  String get intelSortNewest => 'الأحدث';

  @override
  String get intelSortOldest => 'الأقدم';

  @override
  String get intelRefresh => 'تحديث';

  @override
  String get intelPrevious => 'السابق';

  @override
  String get intelNext => 'التالي';

  @override
  String get intelCvss => 'CVSS';

  @override
  String get intelEpss => 'EPSS';

  @override
  String get catRansomware => 'الفدية';

  @override
  String get catZeroDay => 'ثغرة اليوم صفر';

  @override
  String get catPhishing => 'التصيّد';

  @override
  String get catMalware => 'البرمجيات الخبيثة';

  @override
  String get catBreach => 'تسرّب بيانات';

  @override
  String get catVuln => 'ثغرة';

  @override
  String get catAttack => 'هجوم سيبراني';

  @override
  String get catAi => 'الذكاء الاصطناعي';

  @override
  String get catPrivacy => 'الخصوصية';

  @override
  String get catNetwork => 'الشبكات';

  @override
  String get catSoftware => 'البرمجيات';

  @override
  String get catCyber => 'الأمن السيبراني';

  @override
  String get catTech => 'التقنية';

  @override
  String get newsPhishingTitle =>
      'ارتفاع هجمات التصيّد\nيستهدف الحسابات الإلكترونية';

  @override
  String get newsPhishingSource => 'أخبار الأمن السيبراني';

  @override
  String get newsPhishingDate => '25 يناير 2025';

  @override
  String get newsPhishingBody =>
      'رسائل التصيّد تحاول أن تبدو كبنك أو متجر أو شركة تعرفها. راجع المرسل والعنوان قبل أن تضغط، ولا ترسل كلمة المرور أو رمز التحقق.';

  @override
  String get newsUpdateTitle => 'تحديث أمني كبير\nلإصلاح الثغرات';

  @override
  String get newsUpdateSource => 'أمن التقنية';

  @override
  String get newsUpdateDate => '22 يناير 2025';

  @override
  String get newsUpdateBody =>
      'ثبّت التحديثات من المتجر الرسمي أو موقع الجهة نفسها. التحديثات تغلق ثغرات معروفة. تجاهل الملفات التي تصل بالبريد من جهة لا تعرفها.';

  @override
  String get newsMalwareTitle => 'حملة برمجيات خبيثة\nتنتشر عبر البريد';

  @override
  String get newsMalwareSource => 'أمن اليوم';

  @override
  String get newsMalwareDate => '20 يناير 2025';

  @override
  String get newsMalwareBody =>
      'المرفقات والروابط غير المتوقعة طريقة شائعة لانتقال الملفات الضارة. لا تفتح ملفًا لم تكن تنتظره، حتى لو حملت الرسالة اسمًا مألوفًا.';

  @override
  String get newsCloudTitle => 'مخاطر أمن السحابة\nفي ارتفاع';

  @override
  String get newsCloudSource => 'أخبار التقنية';

  @override
  String get newsCloudDate => '18 يناير 2025';

  @override
  String get newsCloudBody =>
      'حسابات السحابة تحفظ البريد والملفات والصور. استخدم كلمة مرور فريدة وفعّل التحقق بخطوتين. راجع نشاط تسجيل الدخول إذا ظهر شيء غير مألوف.';

  @override
  String get tipsScreenTitle => 'نصائح';

  @override
  String get tipsBadge => 'نصائح أساسية للأمن السيبراني';

  @override
  String get tipsActions => 'ماذا تفعل';

  @override
  String get tipsMissing => 'هذه النصيحة غير متاحة.';

  @override
  String get tipsEmpty => 'لا توجد نصائح أمنية منشورة بعد.';

  @override
  String get tipsError => 'تعذر الوصول إلى خدمة النصائح.';

  @override
  String get tipsOffline =>
      'اتصل بالخادم لتحميل النصائح المنشورة. تُعرض عينات محلية في وضع المعاينة.';

  @override
  String get tipEmailTitle => 'كن حذرًا مع البريد';

  @override
  String get tipEmailBody =>
      'تجنّب الضغط على الروابط المشبوهة أو\nفتح المرفقات المجهولة.';

  @override
  String get tipEmailDetail =>
      'قد تستخدم الرسالة اسم شركة تعرفها وتبقى مزيفة. راجع عنوان المرسل كاملًا قبل أن تثق بها، ولا تفتح ملفًا لم تكن تنتظره.';

  @override
  String get tipEmailActions =>
      'راجع عنوان المرسل كاملًا.\nلا تفتح مرفقات غير متوقعة.\nلا ترسل كلمة المرور أو رمز التحقق.';

  @override
  String get tipLinkTitle => 'تحقق من الروابط قبل الضغط';

  @override
  String get tipLinkBody => 'تحقق من الرابط وتأكد أنه من\nمصدر موثوق.';

  @override
  String get tipLinkDetail =>
      'قد يخفي الرابط موقعًا مختلفًا خلف عنوان قصير أو مألوف. اقرأ العنوان كاملًا قبل فتحه، خاصة في رسالة لم تكن تنتظرها.';

  @override
  String get tipLinkActions =>
      'اقرأ العنوان كاملًا قبل الضغط.\nافتح الموقع بالطريقة التي تعرفها.\nغادر الصفحة إذا طلبت كلمة المرور بشكل مفاجئ.';

  @override
  String get tipPrivateTitle => 'حافظ على خصوصية معلوماتك';

  @override
  String get tipPrivateBody =>
      'لا تشارك المعلومات الشخصية أو الحساسة\nعبر الإنترنت.';

  @override
  String get tipPrivateDetail =>
      'كلمات المرور والرموز وأرقام الهوية وبيانات البطاقة لا مكان لها في محادثة أو بريد أو نموذج لم تفتحه بنفسك.';

  @override
  String get tipPrivateActions =>
      'لا ترسل كلمات المرور أو رموز التحقق.\nلا تنشر أرقام الهوية أو البطاقة.\nاستخدم كلمة مرور فريدة للحسابات المهمة.';

  @override
  String get tipDownloadTitle => 'حمّل من مصادر موثوقة';

  @override
  String get tipDownloadBody =>
      'حمّل الملفات من مواقع موثوقة فقط\nوتجنّب المصادر المجهولة.';

  @override
  String get tipDownloadDetail =>
      'الملفات من صفحة مجهولة أو رسالة غير متوقعة قد تحمل برامج ضارة. استخدم المتجر الرسمي أو موقع الجهة نفسها.';

  @override
  String get tipDownloadActions =>
      'استخدم متجر التطبيقات الرسمي إن وُجد.\nلا تثبّت ملفًا أرسله شخص لا تعرفه.\nأغلق الصفحة إذا بدأ التحميل من تلقاء نفسه.';

  @override
  String get tipUpdateTitle => 'حدّث أجهزتك باستمرار';

  @override
  String get tipUpdateBody => 'حدّث النظام والتطبيقات لإصلاح\nمشكلات الأمان.';

  @override
  String get tipUpdateDetail =>
      'التحديثات تغلق ثغرات معروفة في النظام والتطبيقات. ثبّتها من إعدادات الجهاز أو المتجر الرسمي، لا من رابط في رسالة.';

  @override
  String get tipUpdateActions =>
      'فعّل التحديثات للنظام والتطبيقات المهمة.\nثبّت التحديثات من المتجر الرسمي.\nتجاهل ملفات التحديث التي تصل بالبريد.';

  @override
  String get tipWhatsappTitle => 'احذر رموز واتساب المزيفة';

  @override
  String get tipWhatsappBody =>
      'الخدمة الحقيقية لن تستعجلك لكلمة مرور\nأو رمز مكوّن من 6 أرقام.';

  @override
  String get tipWhatsappDetail =>
      'المحتالون يقلّدون أسماء مألوفة ويطلبون الضغط على رابط أو مشاركة رمز. سايبر سنس يرسل الرمز فقط بعد أن تطلبه من التطبيق.';

  @override
  String get tipWhatsappActions =>
      'لا تشارك رمز التحقق من محادثة.\nتجاهل طلبات الدخول أو المال المستعجلة.\nافتح التطبيق بنفسك بدل الضغط على رابط في الرسالة.';

  @override
  String get reportsTitle => 'التقارير';

  @override
  String get reportsOverview => 'نظرة عامة';

  @override
  String get reportsLinksTab => 'الروابط';

  @override
  String get reportsEmailsTab => 'البريد';

  @override
  String get reportsTrend => 'اتجاه المخاطر';

  @override
  String get reportsSummary => 'ملخص الأمان';

  @override
  String get reportsLast7 => 'آخر 7 أيام';

  @override
  String get reportsLast30 => 'آخر 30 يومًا';

  @override
  String get reportsAllTime => 'كل الوقت';

  @override
  String get reportsTotal => 'إجمالي الفحوصات';

  @override
  String get reportsSafe => 'آمن';

  @override
  String get reportsThreats => 'تهديدات';

  @override
  String get reportsEmailScans => 'فحوصات البريد';

  @override
  String get reportsByType => 'التهديدات حسب النوع';

  @override
  String get reportsPhishingLinks => 'روابط التصيّد';

  @override
  String get reportsMaliciousDomains => 'نطاقات ضارة';

  @override
  String get reportsSuspiciousEmails => 'رسائل مشبوهة';

  @override
  String get reportsRecent => 'أحدث التقارير';

  @override
  String get reportsViewAll => 'عرض الكل';

  @override
  String get reportsKindLink => 'رابط';

  @override
  String get reportsKindEmail => 'بريد';

  @override
  String get reportsChipSafe => 'آمن';

  @override
  String get reportsChipPhishing => 'تصيّد';

  @override
  String get reportsChipUnknown => 'غير معروف';

  @override
  String get reportsChipBlocked => 'محظور';

  @override
  String get reportsToday => 'اليوم';

  @override
  String get reportsYesterday => 'أمس';

  @override
  String get reportsEmpty => 'لا توجد فحوصات في هذه الفترة.';

  @override
  String get reportsTrendEmpty => 'لا توجد فحوصات كافية لعرض الاتجاه.';

  @override
  String get gmailTitle => 'جيميل';

  @override
  String get gmailIntro =>
      'قبل الربط يطلب سايبر سينس إذن قراءة جيميل فقط. لا يطلب كلمة مرور Google ولا يمكنه الإرسال أو الحذف أو تعديل الرسائل.';

  @override
  String get gmailConnect => 'اربط جيميل بأمان';

  @override
  String get gmailDisconnect => 'قطع اتصال جيميل';

  @override
  String get gmailDisconnectConfirm =>
      'هذا يحذف إذن جيميل وملخصات الفحص المحفوظة من سايبر سينس.';

  @override
  String get gmailConnected => 'متصل';

  @override
  String get gmailDisconnected => 'غير متصل';

  @override
  String get gmailReadonly => 'إذن قراءة فقط لجيميل';

  @override
  String get gmailPermissionOff => 'جيميل غير متصل';

  @override
  String get gmailExpired => 'رمز الوصول يحتاج تجديدًا عند الفحص التالي.';

  @override
  String get gmailSynced => 'آخر مزامنة';

  @override
  String get gmailScan => 'افحص الرسائل الأخيرة';

  @override
  String get gmailTotal => 'المفحوص';

  @override
  String get gmailSafe => 'آمن';

  @override
  String get gmailSuspicious => 'مشبوه';

  @override
  String get gmailMalicious => 'ضار';

  @override
  String get gmailUnknown => 'غير معروف';

  @override
  String get gmailEmpty =>
      'لا توجد رسائل مفحوصة بعد. الرسالة غير الموجودة هنا لم تُفحص.';

  @override
  String get gmailView => 'عرض التحليل';

  @override
  String get gmailHide => 'إخفاء التحليل';

  @override
  String get gmailOffline =>
      'جيميل متاح عندما يكون التطبيق متصلًا بسايبر سينس.';

  @override
  String get gmailError =>
      'تعذر الوصول إلى جيميل. تحقق من الاتصال ثم أعد المحاولة.';
}
