import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'config/routes/app_router.dart';
import 'config/theme/app_theme.dart';
import 'core/localization/generated/app_localizations.dart';
import 'state/account_controller.dart';
import 'state/auth_controller.dart';
import 'state/gmail_controller.dart';
import 'state/intel_controller.dart';
import 'state/scan_controller.dart';
import 'state/settings_controller.dart';
import 'state/admin_content_controller.dart';
import 'state/tips_controller.dart';

class CyberSenseApp extends StatefulWidget {
  const CyberSenseApp({
    super.key,
    required this.settings,
    required this.auth,
    required this.account,
    required this.scans,
    required this.intel,
    required this.tips,
    required this.adminContent,
    required this.gmail,
  });

  final SettingsController settings;
  final AuthController auth;
  final AccountController account;
  final ScanController scans;
  final IntelController intel;
  final TipsController tips;
  final AdminContentController adminContent;
  final GmailController gmail;

  @override
  State<CyberSenseApp> createState() => _CyberSenseAppState();
}

class _CyberSenseAppState extends State<CyberSenseApp> with WidgetsBindingObserver {
  late final GoRouter _router = createRouter(widget.auth, widget.settings);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    widget.settings.onSystemLocaleChanged();
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsController>.value(value: settings),
        ChangeNotifierProvider<AuthController>.value(value: widget.auth),
        ChangeNotifierProvider<AccountController>.value(value: widget.account),
        ChangeNotifierProvider<ScanController>.value(value: widget.scans),
        ChangeNotifierProvider<IntelController>.value(value: widget.intel),
        ChangeNotifierProvider<TipsController>.value(value: widget.tips),
        ChangeNotifierProvider<AdminContentController>.value(value: widget.adminContent),
        ChangeNotifierProvider<GmailController>.value(value: widget.gmail),
      ],
      child: AnimatedBuilder(
        animation: settings,
        builder: (context, _) {
          final active = settings.resolvedLocale();
          return MaterialApp.router(
            title: 'Cyber Sense',
            debugShowCheckedModeBanner: false,
            locale: active,
            supportedLocales: S.supportedLocales,
            localizationsDelegates: S.localizationsDelegates,
            theme: AppTheme.light(active),
            darkTheme: AppTheme.dark(active),
            themeMode: settings.themeMode,
            routerConfig: _router,
            builder: (context, child) {
              final platform = WidgetsBinding.instance.platformDispatcher.platformBrightness;
              final dark = switch (settings.themeMode) {
                ThemeMode.dark => true,
                ThemeMode.light => false,
                ThemeMode.system => platform == Brightness.dark,
              };
              final forced = dark ? AppTheme.dark(active) : AppTheme.light(active);
              final media = MediaQuery.of(context);
              return Theme(
                data: forced,
                child: MediaQuery(
                  data: media.copyWith(
                    textScaler: media.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.25),
                    // Keep iOS controls on the app theme. Otherwise a dark phone
                    // paints white glyphs on the light-mode fields.
                    platformBrightness: forced.brightness,
                  ),
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
