import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/theme/app_colors.dart';
import '../../core/extensions/context_x.dart';
import '../../core/utils/messages.dart';
import '../../core/widgets/cs_layout.dart';
import '../../state/auth_controller.dart';
import '../dashboard/user_dashboard_screen.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell, required this.admin});

  final StatefulNavigationShell shell;
  final bool admin;

  @override
  Widget build(BuildContext context) {
    return _GuestTransferHost(
      child: Scaffold(
      backgroundColor: context.isDark ? AppColors.darkScaffold : Colors.white,
      body: shell,
      bottomNavigationBar: admin
          ? _AdminNav(
              index: shell.currentIndex,
              onSelect: (index) => shell.goBranch(
                index,
                initialLocation: index == shell.currentIndex,
              ),
            )
          : _UserNav(
              index: shell.currentIndex,
              onSelect: (index) => shell.goBranch(
                index,
                initialLocation: index == shell.currentIndex,
              ),
            ),
      ),
    );
  }
}

class _GuestTransferHost extends StatefulWidget {
  const _GuestTransferHost({required this.child});

  final Widget child;

  @override
  State<_GuestTransferHost> createState() => _GuestTransferHostState();
}

class _GuestTransferHostState extends State<_GuestTransferHost> {
  AuthController? _auth;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _offer());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthController>();
    if (!identical(_auth, auth)) {
      _auth?.removeListener(_offer);
      _auth = auth;
      _auth!.addListener(_offer);
    }
  }

  @override
  void dispose() {
    _auth?.removeListener(_offer);
    super.dispose();
  }

  Future<void> _offer() async {
    final auth = _auth;
    if (auth == null || !auth.pendingGuestTransfer || _asking || !mounted) return;
    _asking = true;
    final s = context.s;
    final move = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(s.guestTransferTitle),
        content: Text(s.guestTransferBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.guestTransferNo)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.guestTransferYes)),
        ],
      ),
    );
    if (!mounted) return;
    try {
      if (move == true) {
        await auth.transferGuestScans();
      } else {
        await auth.forgetGuestToken();
      }
    } catch (error) {
      if (mounted) showAppMessage(context, messageFor(s, error), error: true);
      auth.pendingGuestTransfer = true;
      return;
    } finally {
      _asking = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _AdminNav extends StatelessWidget {
  const _AdminNav({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final dark = context.isDark;
    final idle = dark ? Colors.white : HomeColors.navy;
    final items = [
      (Icons.dashboard_rounded, s.dashboard),
      (Icons.people_alt_rounded, s.usersShort),
      (Icons.person_outline_rounded, s.profile),
      (Icons.settings_outlined, s.settings),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? AppColors.darkSurface : Colors.white,
        boxShadow: [
          BoxShadow(
            color: dark ? Colors.black.withValues(alpha: 0.35) : const Color(0xFFB7E7F2).withValues(alpha: 0.55),
            blurRadius: 16,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onSelect(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(items[i].$1, size: 22, color: i == index ? HomeColors.teal : idle),
                        const SizedBox(height: 2),
                        Text(
                          items[i].$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                            color: i == index ? HomeColors.teal : idle,
                          ),
                        ),
                        const SizedBox(height: 3),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: i == index ? 22 : 0,
                          height: 2.5,
                          decoration: BoxDecoration(color: HomeColors.teal, borderRadius: BorderRadius.circular(2)),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserNav extends StatelessWidget {
  const _UserNav({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final dark = context.isDark;
    final idle = dark ? Colors.white : HomeColors.navy;
    final items = [
      (Icons.home_rounded, s.navHome),
      (Icons.crop_free_rounded, s.navScan),
      (Icons.bar_chart_rounded, s.navReports),
      (Icons.lightbulb_outline_rounded, s.navTips),
      (Icons.newspaper_outlined, s.navNews),
      (Icons.person_outline_rounded, s.navAccount),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? AppColors.darkSurface : Colors.white,
        boxShadow: [
          BoxShadow(
            color: dark ? Colors.black.withValues(alpha: 0.35) : const Color(0xFFB7E7F2).withValues(alpha: 0.55),
            blurRadius: 16,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onSelect(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: i == index ? 36 : 28,
                          height: i == index ? 32 : 24,
                          alignment: Alignment.center,
                          decoration: i == index
                              ? BoxDecoration(
                                  color: dark ? AppColors.darkTint : const Color(0xFFE7FBF6),
                                  borderRadius: BorderRadius.circular(16),
                                )
                              : null,
                          child: Icon(
                            items[i].$1,
                            size: 22,
                            color: i == index ? HomeColors.teal : idle,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          items[i].$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: i == index
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: i == index ? HomeColors.teal : idle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
