import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/theme/app_colors.dart';
import '../../core/extensions/context_x.dart';
import '../../core/utils/messages.dart';
import '../../core/widgets/brand.dart';
import '../../data/models.dart';
import '../../state/account_controller.dart';
import '../../state/auth_controller.dart';
import 'user_dashboard_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    final account = context.read<AccountController>();
    await Future.wait([account.loadStats(), account.loadUsers()]);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final account = context.watch<AccountController>();
    final name = context.watch<AuthController>().user?.fullName.trim() ?? '';
    final stats = account.stats;
    final loading = account.loadingStats && stats == null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (context.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: context.isDark ? AppColors.darkScaffold : const Color(0xFFF7FBFE),
        body: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _AdminBackdropPainter(dark: context.isDark))),
              RefreshIndicator(
                color: HomeColors.tealDeep,
                onRefresh: _load,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        _WelcomeHeader(name: name.isEmpty ? s.roleAdmin : name, subtitle: s.adminSubtitle),
                        const SizedBox(height: 18),
                        const _ManageButton(
                          icon: Icons.lightbulb_outline_rounded,
                          tips: true,
                        ),
                        const SizedBox(height: 10),
                        const _ManageButton(
                          icon: Icons.newspaper_rounded,
                          tips: false,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.adminManageHint,
                          style: const TextStyle(color: Color(0xFF8AA0B8), fontSize: 12.5, height: 1.3),
                        ),
                        if (account.statsError != null) ...[
                          const SizedBox(height: 12),
                          _ErrorLine(message: messageFor(s, account.statsError!), onRetry: _load),
                        ],
                        const SizedBox(height: 16),
                        _StatGrid(
                          loading: loading,
                          total: stats?.total ?? 0,
                          active: stats?.active ?? 0,
                          banned: stats?.banned ?? 0,
                          inactive: stats?.inactive ?? 0,
                          onOpen: () => context.go('/admin/users'),
                        ),
                        const SizedBox(height: 16),
                        _RecentCard(
                          users: account.users.take(4).toList(),
                          loading: account.loadingUsers && account.users.isEmpty,
                          onViewAll: () => context.go('/admin/users'),
                        ),
                        const SizedBox(height: 28),
                      ],
                    ),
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

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.name, required this.subtitle});

  final String name;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const ShieldEyeMark(size: 54),
        Container(
          width: 1.4,
          height: 46,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          color: const Color(0xFFB7EDE4),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.adminWelcomeLine,
                style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 22, height: 1.15),
              ),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF14C4B0), fontWeight: FontWeight.w800, fontSize: 22, height: 1.15),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(color: context.isDark ? const Color(0xFFD1D5DB) : const Color(0xFF8AA0B8), fontSize: 12.5, height: 1.25, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const _ShieldLock(),
      ],
    );
  }
}

class _ShieldLock extends StatelessWidget {
  const _ShieldLock();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: const BoxDecoration(color: Color(0xFFE7F6FB), shape: BoxShape.circle),
      alignment: Alignment.center,
      child: const Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.shield_outlined, color: Color(0xFF1CC4B3), size: 30),
          Padding(
            padding: EdgeInsets.only(top: 3),
            child: Icon(Icons.lock_outline_rounded, color: Color(0xFF1CC4B3), size: 12),
          ),
        ],
      ),
    );
  }
}

class _ManageButton extends StatelessWidget {
  const _ManageButton({required this.icon, required this.tips});

  final IconData icon;
  final bool tips;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () => context.push(tips ? '/admin/home/content' : '/admin/home/news'),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: tips ? const LinearGradient(colors: [Color(0xFF1B8F86), Color(0xFF17C6B2)]) : null,
            color: tips ? null : context.card,
            border: tips ? null : Border.all(color: const Color(0xFFD7F3EE)),
            boxShadow: const [BoxShadow(color: Color(0x2217C6B2), blurRadius: 12, offset: Offset(0, 6))],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(icon, color: tips ? Colors.white : const Color(0xFF14C4B0), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tips ? s.tipsScreenTitle : s.newsScreenTitle,
                    style: TextStyle(color: tips ? Colors.white : context.ink, fontWeight: FontWeight.w700, fontSize: 15.5),
                  ),
                ),
                Icon(rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: tips ? Colors.white : const Color(0xFF14C4B0), size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({
    required this.loading,
    required this.total,
    required this.active,
    required this.banned,
    required this.inactive,
    required this.onOpen,
  });

  final bool loading;
  final int total;
  final int active;
  final int banned;
  final int inactive;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final cards = [
      _StatData(s.totalUsers, s.adminStatTotalBody, total, const Color(0xFFE7F8F5), const Color(0xFF12C4B0), Icons.people_alt_rounded),
      _StatData(s.activeUsers, s.adminStatActiveBody, active, const Color(0xFFE8F8EE), const Color(0xFF22A85A), Icons.verified_rounded),
      _StatData(s.bannedUsers, s.adminStatBannedBody, banned, const Color(0xFFFDECEC), const Color(0xFFF04444), Icons.block_rounded),
      _StatData(s.inactiveUsers, s.adminStatInactiveBody, inactive, const Color(0xFFF3EEFB), const Color(0xFF9B59E8), Icons.pause_circle_filled_rounded),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.02,
      children: [for (final card in cards) _StatCard(data: card, loading: loading, onTap: onOpen)],
    );
  }
}

class _StatData {
  const _StatData(this.title, this.body, this.value, this.background, this.accent, this.icon);

  final String title;
  final String body;
  final int value;
  final Color background;
  final Color accent;
  final IconData icon;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data, required this.loading, required this.onTap});

  final _StatData data;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Material(
      color: context.wash(data.background, data.accent),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: data.accent.withValues(alpha: 0.16), shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Icon(data.icon, color: data.accent, size: 20),
                  ),
                  const Spacer(),
                  Icon(rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: const Color(0xFF9BB0C9), size: 20),
                ],
              ),
              const SizedBox(height: 12),
              if (loading)
                const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              else
                Text('${data.value}', style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 26, height: 1.1)),
              const SizedBox(height: 2),
              Text(data.title, style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 15, height: 1.15)),
              const SizedBox(height: 4),
              Expanded(
                child: Text(
                  data.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF7E93B0), fontSize: 12, height: 1.2, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.users, required this.loading, required this.onViewAll});

  final List<UserProfile> users;
  final bool loading;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Color(0x14304A6E), blurRadius: 18, offset: Offset(0, 8))],
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.schedule_rounded, color: Color(0xFF14C4B0), size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(s.recentUsers, style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              TextButton(
                onPressed: onViewAll,
                style: TextButton.styleFrom(foregroundColor: const Color(0xFF14C4B0), padding: const EdgeInsets.symmetric(horizontal: 6)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.viewAll, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    Icon(rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, size: 18),
                  ],
                ),
              ),
            ],
          ),
          if (loading)
            const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(strokeWidth: 2))
          else if (users.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(s.noUsersFound, style: const TextStyle(color: Color(0xFF8AA0B8), fontSize: 13)),
              ),
            )
          else
            for (final user in users)
              _AccountRow(name: user.fullName, email: user.email, admin: user.isAdmin),
        ],
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.name, required this.email, required this.admin});

  final String name;
  final String email;
  final bool admin;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final accent = admin ? const Color(0xFF22A85A) : const Color(0xFF14C4B0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const Icon(Icons.person_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 14.5)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.mail_outline_rounded, size: 13, color: accent),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(email, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF7E93B0), fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
            child: Text(
              admin ? s.roleAdmin : s.roleUser,
              style: TextStyle(color: accent, fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      children: [
        Expanded(child: Text(message, style: const TextStyle(color: HomeColors.red, fontSize: 13))),
        TextButton(onPressed: () => onRetry(), child: Text(s.retry)),
      ],
    );
  }
}

class _AdminBackdropPainter extends CustomPainter {
  const _AdminBackdropPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(Offset(size.width * 1.05, -size.height * 0.02), size.width * 0.55, Paint()..color = AppColors.decorBlob(dark));
    canvas.drawCircle(Offset(size.width * 0.92, size.height * 0.08), 5, Paint()..color = AppColors.decorSpark(dark));
    final swoosh = Path()
      ..moveTo(size.width * 0.55, 0)
      ..quadraticBezierTo(size.width * 0.78, size.height * 0.08, size.width, size.height * 0.16);
    canvas.drawPath(swoosh, Paint()..style = PaintingStyle.stroke..strokeWidth = 18..color = AppColors.decorBand(dark)..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _AdminBackdropPainter oldDelegate) => oldDelegate.dark != dark;
}
