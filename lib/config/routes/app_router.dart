import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/activity/activity_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/otp_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/auth/welcome_screen.dart';
import '../../features/admin/admin_content_screen.dart';
import '../../features/dashboard/admin_dashboard_screen.dart';
import '../../features/dashboard/home_tabs.dart';
import '../../features/gmail/gmail_screen.dart';
import '../../features/dashboard/user_dashboard_screen.dart';
import '../../features/news/news_screen.dart';
import '../../features/tips/tips_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/scan/reports_dashboard.dart';
import '../../features/scan/scan_screens.dart';
import '../../features/sessions/sessions_screen.dart';
import '../../features/settings/biometric_login_screen.dart';
import '../../features/settings/privacy_message_screen.dart';
import '../../features/settings/privacy_notice_screen.dart';
import '../../features/settings/privacy_policy_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/users/user_management_screen.dart';
import '../../state/auth_controller.dart';
import '../../state/settings_controller.dart';

GoRouter createRouter(AuthController auth, SettingsController settings) {
  final rootKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/',
    refreshListenable: Listenable.merge([auth, settings]),
    redirect: (context, state) {
      final loc = state.matchedLocation;
      if (!auth.ready) return loc == '/' ? null : '/';

      final authed = auth.isAuthenticated;
      final onboarding = settings.onboardingDone;
      const public = {'/onboarding', '/welcome', '/login', '/signup', '/otp', '/forgot-password', '/reset-password'};

      if (loc == '/') {
        if (!onboarding) return '/onboarding';
        if (!authed) return '/welcome';
        if (auth.user != null && !auth.user!.privacyAccepted) return '/privacy-message';
        return auth.isAdmin ? '/admin/home' : '/app/home';
      }
      if (!onboarding && loc != '/onboarding') return '/onboarding';
      if (!authed && !public.contains(loc)) return '/welcome';
      if (loc == '/otp' && auth.pendingChallenge == null) return '/login';
      const consentReading = {'/privacy-message', '/privacy-notice', '/privacy'};
      if (authed && auth.user != null && !auth.user!.privacyAccepted && !consentReading.contains(loc)) return '/privacy-message';
      final authScreen = loc == '/welcome' || loc == '/login' || loc == '/signup' || loc == '/onboarding' || (loc == '/otp' && auth.pendingChallenge?.purpose != 'reset');
      if (authed && auth.user != null && authScreen) {
        return auth.isAdmin ? '/admin/home' : '/app/home';
      }
      if (authed && auth.isGuest && (loc == '/welcome' || loc == '/onboarding')) return '/app/home';
      if (authed && auth.isAdmin && loc.startsWith('/app')) return '/admin/home';
      if (authed && !auth.isAdmin && loc.startsWith('/admin')) return '/app/home';
      if (loc == '/app/profile') return '/app/account';
      if (loc == '/app/activity') return '/app/home/activity';
      if (loc == '/app/settings' || loc.startsWith('/app/settings/')) return loc.replaceFirst('/app/settings', '/app/account/settings');
      return null;
    },
    routes: [
      GoRoute(path: '/', pageBuilder: (context, state) => _page(state, const SplashScreen())),
      GoRoute(path: '/onboarding', pageBuilder: (context, state) => _page(state, const OnboardingScreen())),
      GoRoute(path: '/welcome', pageBuilder: (context, state) => _page(state, const WelcomeScreen())),
      GoRoute(path: '/login', pageBuilder: (context, state) => _page(state, const LoginScreen())),
      GoRoute(path: '/signup', pageBuilder: (context, state) => _page(state, const SignupScreen())),
      GoRoute(path: '/otp', pageBuilder: (context, state) => _page(state, const OtpScreen())),
      GoRoute(path: '/forgot-password', pageBuilder: (context, state) => _page(state, const ForgotPasswordScreen())),
      GoRoute(path: '/reset-password', pageBuilder: (context, state) => _page(state, const ResetPasswordScreen())),
      GoRoute(path: '/privacy-message', pageBuilder: (context, state) => _page(state, const PrivacyMessageScreen())),
      GoRoute(path: '/privacy-notice', pageBuilder: (context, state) => _page(state, const PrivacyNoticeScreen())),
      GoRoute(
        path: '/privacy',
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) => _page(state, const PrivacyPolicyScreen()),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell, admin: false),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/app/home',
              builder: (_, __) => const UserDashboardScreen(),
              routes: [
                GoRoute(path: 'link', builder: (_, __) => const LinkScanScreen()),
                GoRoute(path: 'email', builder: (_, __) => const EmailScanScreen()),
                GoRoute(path: 'threats', builder: (_, __) => const ThreatOverviewScreen()),
                GoRoute(
                  path: 'reports',
                  builder: (_, __) => const ScanReportsScreen(),
                  routes: [
                    GoRoute(path: 'all', builder: (_, __) => const ReportsListScreen()),
                    GoRoute(path: 'item/:id', builder: (_, state) => ReportDetailScreen(id: state.pathParameters['id']!)),
                  ],
                ),
                GoRoute(path: 'activity', builder: (_, __) => const ActivityScreen()),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/app/scan',
              builder: (_, __) => const ScanHubScreen(),
              routes: [
                GoRoute(path: 'email', builder: (_, __) => const GmailScreen()),
                GoRoute(path: 'gmail', builder: (_, __) => const GmailScreen()),
                GoRoute(path: 'link', builder: (_, __) => const LinkScanScreen()),
                GoRoute(path: 'threats', builder: (_, __) => const ThreatOverviewScreen()),
                GoRoute(path: 'activity', builder: (_, __) => const ActivityScreen()),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/app/reports',
              builder: (_, __) => const ScanReportsScreen(),
              routes: [
                GoRoute(path: 'all', builder: (_, __) => const ReportsListScreen()),
                GoRoute(path: 'item/:id', builder: (_, state) => ReportDetailScreen(id: state.pathParameters['id']!)),
                GoRoute(path: 'activity', builder: (_, __) => const ActivityScreen()),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/app/tips',
              builder: (_, __) => const TipsScreen(),
              routes: [
                GoRoute(path: 'tip/:id', builder: (_, state) => TipDetailsScreen(id: state.pathParameters['id']!)),
                GoRoute(path: 'activity', builder: (_, __) => const ActivityScreen()),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/app/news',
              builder: (_, __) => const NewsScreen(),
              routes: [
                GoRoute(path: 'all', builder: (_, __) => const NewsScreen()),
                GoRoute(path: 'article/:id', builder: (_, state) => NewsArticleScreen(id: state.pathParameters['id']!)),
                GoRoute(path: 'activity', builder: (_, __) => const ActivityScreen()),
              ],
            ),
          ]),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/app/account',
                builder: (_, __) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (_, __) => const SettingsScreen(
                      sessionsPath: '/app/account/settings/sessions',
                      activityPath: '/app/account/activity',
                      biometricPath: '/app/account/settings/biometric',
                    ),
                    routes: [
                      GoRoute(path: 'sessions', builder: (_, __) => const SessionsScreen()),
                      GoRoute(path: 'biometric', builder: (_, __) => const BiometricLoginScreen()),
                    ],
                  ),
                  GoRoute(path: 'activity', builder: (_, __) => const ActivityScreen()),
                  GoRoute(path: 'gmail', builder: (_, __) => const GmailScreen()),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell, admin: true),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/home',
                builder: (_, __) => const AdminDashboardScreen(),
                routes: [
                  GoRoute(path: 'activity', builder: (_, __) => const ActivityScreen()),
                  GoRoute(path: 'content', builder: (_, __) => const AdminContentScreen(kind: AdminContentKind.tips)),
                  GoRoute(path: 'news', builder: (_, __) => const AdminContentScreen(kind: AdminContentKind.news)),
                  GoRoute(
                    path: 'tips/tip/:id',
                    builder: (_, state) => TipDetailsScreen(id: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(routes: [GoRoute(path: '/admin/users', builder: (_, __) => const UserManagementScreen())]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/admin/profile',
              builder: (_, __) => const ProfileScreen(),
              routes: [GoRoute(path: 'gmail', builder: (_, __) => const GmailScreen())],
            ),
          ]),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/settings',
                builder: (_, __) => const SettingsScreen(
                  sessionsPath: '/admin/settings/sessions',
                  activityPath: '/admin/home/activity',
                  biometricPath: '/admin/settings/biometric',
                ),
                routes: [
                  GoRoute(path: 'sessions', builder: (_, __) => const SessionsScreen()),
                  GoRoute(path: 'biometric', builder: (_, __) => const BiometricLoginScreen()),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

Page<void> _page(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 600),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, secondary, child) {
      final slide = Tween<Offset>(begin: const Offset(0, 0.035), end: Offset.zero).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      return FadeTransition(opacity: animation, child: SlideTransition(position: slide, child: child));
    },
  );
}
