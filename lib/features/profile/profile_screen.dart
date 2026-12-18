import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/country_codes.dart';
import '../../config/theme/app_colors.dart';
import '../../core/extensions/context_x.dart';
import '../../core/utils/messages.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_chrome.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/cs_controls.dart';
import '../../core/widgets/password_rules.dart';
import '../../core/widgets/cs_layout.dart';
import '../../state/auth_controller.dart';
import '../dashboard/user_dashboard_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _passwordForm = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _nextFocus = FocusNode();
  final _confirm = TextEditingController();
  late CountryDial _country;
  bool _editing = false;
  bool _passwordOpen = false;
  bool _saving = false;
  bool _changing = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthController>().user;
    _name = TextEditingController(text: user?.fullName ?? '');
    _phone = TextEditingController(text: user?.phoneNational ?? '');
    _country = countryByDial(user?.countryCode ?? '+968');
    _next.addListener(_refreshPassword);
    _nextFocus.addListener(_refreshPassword);
  }

  void _refreshPassword() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _current.dispose();
    _next.removeListener(_refreshPassword);
    _nextFocus.removeListener(_refreshPassword);
    _nextFocus.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final auth = context.watch<AuthController>();
    final user = auth.user;
    if (user == null) {
      if (!auth.isGuest) return const Scaffold(body: SizedBox.shrink());
      return Scaffold(
        backgroundColor: context.page,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.guestHello, style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 28)),
                const SizedBox(height: 8),
                Text(s.guestBody, style: TextStyle(color: context.muted, fontSize: 15, height: 1.35)),
                const SizedBox(height: 20),
                CsButton(label: s.guestCreateAccount, onPressed: () => context.push('/signup')),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => auth.endGuestSession(),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), foregroundColor: HomeColors.red),
                  child: Text(s.logout),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final validators = AppValidators(s);
    final phone = '${user.countryCode} ${user.phoneNational}';
    final admin = user.isAdmin;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.overlay,
      child: Scaffold(
      backgroundColor: context.page,
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _AccountWavePainter(dark: context.isDark))),
          SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
          children: [
            _AccountHeader(
              onBack: () => context.canPop() ? context.pop() : context.go(admin ? '/admin/home' : '/app/home'),
              onBell: () => openActivity(context),
            ),
            const SizedBox(height: 6),
            Text(s.navAccount, style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 30, height: 1.05)),
            const SizedBox(height: 18),
            Center(child: _ProfileAvatar(name: user.fullName)),
            const SizedBox(height: 14),
            Text(user.fullName, textAlign: TextAlign.center, style: TextStyle(color: context.ink, fontWeight: FontWeight.w800, fontSize: 22)),
            const SizedBox(height: 4),
            Text(user.isAdmin ? s.roleAdmin : s.roleUser, textAlign: TextAlign.center, style: TextStyle(color: context.muted, fontWeight: FontWeight.w500, fontSize: 14)),
            const SizedBox(height: 22),
            _ProfileCard(
              children: [
                _ProfileRow(icon: Icons.mail_outline_rounded, label: s.email, value: user.email),
                _ProfileRow(icon: Icons.phone_outlined, label: s.phoneNumber, value: phone),
                _ProfileRow(icon: Icons.calendar_today_outlined, label: s.memberSince, value: formatWhen(context, user.createdAt)),
              ],
            ),
            const SizedBox(height: 16),
            if (_editing)
              Form(
                key: _form,
                child: Column(
                  children: [
                    CsTextField(controller: _name, label: s.fullName, validator: validators.name),
                    const SizedBox(height: 12),
                    PhoneField(
                      controller: _phone,
                      country: _country,
                      onCountry: (value) => setState(() => _country = value),
                      validator: _country.iso == 'OM' ? (value) => validators.omanPhone(value) : validators.phone,
                      maxLength: _country.iso == 'OM' ? 8 : null,
                      digitsOnly: _country.iso == 'OM',
                      helper: _country.iso == 'OM' ? s.validationOmanPhone : null,
                    ),
                    const SizedBox(height: 12),
                    CsButton(label: s.saveChanges, loading: _saving, onPressed: _save),
                  ],
                ),
              )
            else
              _ProfileAction(
                icon: Icons.edit_outlined,
                label: s.editProfile,
                onTap: () => setState(() => _editing = true),
              ),
            if (_editing)
              TextButton(
                onPressed: () {
                  _name.text = user.fullName;
                  _phone.text = user.phoneNational;
                  _country = countryByDial(user.countryCode);
                  setState(() => _editing = false);
                },
                child: Text(s.cancel),
              ),
            const SizedBox(height: 8),
            _ProfileAction(
              icon: Icons.lock_outline_rounded,
              label: s.changePassword,
              onTap: () => setState(() => _passwordOpen = !_passwordOpen),
            ),
            if (_passwordOpen) ...[
              const SizedBox(height: 12),
              Form(
                key: _passwordForm,
                child: Column(
                  children: [
                    PasswordField(controller: _current, label: s.currentPassword, validator: validators.loginPassword),
                    const SizedBox(height: 12),
                    PasswordField(controller: _next, focusNode: _nextFocus, label: s.newPassword, validator: validators.password, autovalidateMode: AutovalidateMode.onUserInteraction),
                    PasswordRules(password: _next.text, visible: _nextFocus.hasFocus),
                    const SizedBox(height: 12),
                    PasswordField(
                      controller: _confirm,
                      label: s.confirmNewPassword,
                      validator: (value) => validators.confirmPassword(value, _next.text),
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                    ),
                    const SizedBox(height: 12),
                    CsButton(label: s.changePassword, loading: _changing, onPressed: _changePassword),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            _ProfileAction(
              icon: Icons.mail_outline_rounded,
              label: s.gmailTitle,
              onTap: () => context.push(user.isAdmin ? '/admin/profile/gmail' : '/app/account/gmail'),
            ),
            _ProfileAction(
              icon: Icons.settings_outlined,
              label: s.settings,
              onTap: () => context.push(user.isAdmin ? '/admin/settings' : '/app/account/settings'),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () async {
                final ok = await confirmAction(
                  context,
                  title: s.deleteAccount,
                  message: s.deleteAccountConfirm,
                  confirmLabel: s.deleteAccount,
                );
                if (!ok || !context.mounted) return;
                try {
                  // Self-erasure: backend removes scans/Gmail locally and anonymizes identity.
                  await context.read<AuthController>().deleteAccount();
                } catch (error) {
                  if (context.mounted) showAppMessage(context, messageFor(s, error), error: true);
                }
              },
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(s.deleteAccount),
              style: OutlinedButton.styleFrom(
                foregroundColor: HomeColors.red,
                side: const BorderSide(color: HomeColors.red),
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final ok = await confirmAction(context, title: s.logout, message: s.logoutConfirm, confirmLabel: s.logout);
                if (!ok || !context.mounted) return;
                await context.read<AuthController>().logout();
              },
              icon: const Icon(Icons.logout),
              label: Text(s.logout),
              style: OutlinedButton.styleFrom(
                foregroundColor: HomeColors.red,
                side: const BorderSide(color: HomeColors.red),
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 36),
          ],
        ),
          ),
        ],
      ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<AuthController>().updateProfile(fullName: _name.text, countryCode: _country.dial, phone: _phone.text);
      if (!mounted) return;
      setState(() => _editing = false);
      showAppMessage(context, context.s.profileUpdated);
    } catch (error) {
      if (mounted) showAppMessage(context, messageFor(context.s, error), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changePassword() async {
    if (!_passwordForm.currentState!.validate()) return;
    setState(() => _changing = true);
    try {
      await context.read<AuthController>().changePassword(currentPassword: _current.text, newPassword: _next.text);
      if (!mounted) return;
      _current.clear();
      _next.clear();
      _confirm.clear();
      setState(() => _passwordOpen = false);
      showAppMessage(context, context.s.passwordChanged);
    } catch (error) {
      if (mounted) showAppMessage(context, messageFor(context.s, error), error: true);
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: const BoxDecoration(color: Color(0xFFE7FBF6), shape: BoxShape.circle),
      child: InitialsAvatar(name: name, size: 92),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: const Color(0xFFB7D7EA).withValues(alpha: 0.45), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 56, color: Color(0xFFE7EEF2)),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: HomeColors.teal, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: context.muted, fontSize: 12, fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(color: context.ink, fontSize: 15, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: context.card,
        borderRadius: BorderRadius.circular(16),
        elevation: 0,
        shadowColor: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: BoxDecoration(
              color: context.card,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: const Color(0xFFB7D7EA).withValues(alpha: 0.4), blurRadius: 14, offset: const Offset(0, 5))],
            ),
            child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: HomeColors.teal, size: 22),
                const SizedBox(width: 12),
                Expanded(child: Text(label, style: TextStyle(color: context.ink, fontWeight: FontWeight.w700, fontSize: 15))),
                Icon(Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right, color: context.muted),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({required this.onBack, required this.onBell});

  final VoidCallback onBack;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) {
    final back = Directionality.of(context) == TextDirection.rtl ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded;
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconButton(
              onPressed: onBack,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: Icon(back, size: 18, color: context.ink),
            ),
          ),
          const ShieldEyeMark(size: 48),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IconButton(
              onPressed: onBell,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: Icon(Icons.notifications_none_rounded, size: 24, color: context.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountWavePainter extends CustomPainter {
  const _AccountWavePainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(Offset(-size.width * 0.08, size.height * 0.02), size.width * 0.36, Paint()..color = AppColors.decorBlob(dark));
    canvas.drawCircle(Offset(size.width * 0.9, size.height * 0.1), 4, Paint()..color = AppColors.decorSpark(dark));
    final line = Path()
      ..moveTo(0, size.height * 0.9)
      ..quadraticBezierTo(size.width * 0.32, size.height * 0.82, size.width * 0.62, size.height * 0.92)
      ..quadraticBezierTo(size.width * 0.84, size.height * 0.98, size.width, size.height * 0.88);
    canvas.drawPath(line, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.4..color = AppColors.decorLine(dark));
    canvas.drawCircle(Offset(size.width * 0.76, size.height * 0.94), 4, Paint()..color = AppColors.decorDot);
  }

  @override
  bool shouldRepaint(covariant _AccountWavePainter oldDelegate) => oldDelegate.dark != dark;
}
