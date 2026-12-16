// Account: who you are, your driver's licence check, wallet and saved cars, settings (night
// mode, fingerprint sign-in), help, and signing out. Only controls that do something are here.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';

class UserProfileScreen extends ConsumerStatefulWidget {
  const UserProfileScreen({super.key});

  @override
  ConsumerState<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends ConsumerState<UserProfileScreen> {
  bool _fingerprint = false;

  @override
  void initState() {
    super.initState();
    BiometricAuthService.isBiometricEnabled().then((on) {
      if (mounted) setState(() => _fingerprint = on);
    }).catchError((_) {});
  }

  Future<void> _toggleFingerprint(UserModel user, bool enable) async {
    if (enable) {
      final ok = await BiometricAuthService.authenticate(
        context: context,
        title: 'Turn on fingerprint sign-in',
        localizedReason: 'Scan your fingerprint to sign in to Velix on this phone',
        actionName: 'Turn on',
      );
      if (!ok || !mounted) return;
      await BiometricAuthService.registerBiometrics(email: user.email, fullName: user.fullName, role: 'user');
      if (!mounted) return;
      setState(() => _fingerprint = true);
      VelixToast.showSuccess(context, 'Fingerprint sign-in is on for this phone.');
    } else {
      await BiometricAuthService.disableBiometrics();
      if (!mounted) return;
      setState(() => _fingerprint = false);
      VelixToast.showSuccess(context, 'Fingerprint sign-in is off.');
    }
  }

  Future<void> _editProfile(UserModel user) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EditProfileSheet(user: user),
    );
  }

  Future<void> _signOut() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text("You'll need your email and password to sign in again."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(ctx).colorScheme.error),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await ref.read(userAuthProvider.notifier).signOut();
    if (mounted) context.go(AppRoutes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(userAuthProvider);
    final user = auth.user;
    if (user == null) {
      return Scaffold(
        body: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const VelixHeaderBand('Account'),
              Expanded(
                child: Center(
                  child: VelixStatePanel(
                    icon: Icons.person_outline_rounded,
                    title: "You're browsing as a guest",
                    message: 'Sign in to request cars, pay and see your bookings.',
                    action: 'Sign in',
                    onAction: () => context.push(AppRoutes.signIn),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: VelixButton('Create an account', onPressed: () => context.push(AppRoutes.createAccount)),
              ),
            ],
          ),
        ),
      );
    }

    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final wallet = ref.watch(walletProvider).valueOrNull;
    final saved = ref.watch(favoriteIdsProvider).valueOrNull?.length ?? 0;
    final unread = (ref.watch(userNotificationsProvider).valueOrNull ?? const []).where((n) => !n.isRead).length;
    final night = ref.watch(appThemeModeProvider) == ThemeMode.dark;
    final licence = (user.licenseVerificationStatus ?? 'UNVERIFIED').toUpperCase();

    return Scaffold(
      body: Column(
        children: [
          const VelixHeaderBand('Account'),
          Expanded(
            child: ListView(
          padding: const EdgeInsets.only(top: 16, bottom: 32),
          children: [

            // Who you are.
            VelixGroup(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
                  child: Row(
                    children: [
                      VelixAvatar(name: user.fullName, imageUrl: user.avatarUrl, size: 56),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.fullName, style: text.titleMedium!.copyWith(fontWeight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            Text(user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant)),
                            if (user.phone.isNotEmpty)
                              VelixNum(user.phone,
                                  style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant),
                                  weight: FontWeight.w500),
                          ],
                        ),
                      ),
                      VelixButton.quiet('Edit', onPressed: () => _editProfile(user)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Driver's licence: what the partner checks at pickup.
            switch (licence) {
              'VERIFIED' => const VelixBanner(
                  tone: BannerTone.success,
                  icon: Icons.verified_outlined,
                  title: "Driver's licence verified",
                  body: "You're ready to pick up cars.",
                ),
              'PENDING' => const VelixBanner(
                  tone: BannerTone.neutral,
                  icon: Icons.hourglass_top_rounded,
                  title: "Driver's licence in review",
                  body: "We'll tell you when it's checked, usually within a day.",
                ),
              'REJECTED' => VelixBanner(
                  tone: BannerTone.alert,
                  icon: Icons.error_outline_rounded,
                  title: "Your licence wasn't accepted",
                  body: 'Send a clearer photo of the front and back.',
                  trailing:
                      VelixButton.quiet('Send again', onPressed: () => context.push(AppRoutes.identityVerification)),
                ),
              _ => VelixBanner(
                  tone: BannerTone.warning,
                  icon: Icons.badge_outlined,
                  title: "Add your driver's licence",
                  body: 'Needed before you can pick up a car.',
                  trailing: VelixButton.quiet('Add', onPressed: () => context.push(AppRoutes.identityVerification)),
                ),
            },

            VelixSection(
              title: 'Your Velix',
              padChild: false,
              child: VelixGroup(
                children: [
                  VelixRow(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Wallet',
                    trailing: wallet == null
                        ? null
                        : VelixNum(formatNaira(wallet.balance),
                            style: text.bodyMedium!.copyWith(color: scheme.onSurfaceVariant)),
                    chevron: true,
                    onTap: () => context.push(AppRoutes.wallet),
                  ),
                  VelixRow(
                    icon: Icons.favorite_border_rounded,
                    title: 'Saved cars',
                    value: saved == 0 ? null : '$saved',
                    onTap: () => context.push(AppRoutes.favorites),
                  ),
                  VelixRow(
                    icon: Icons.notifications_none_rounded,
                    title: 'Notifications',
                    trailing: unread == 0 ? null : VelixTag('$unread new', tone: VelixTagTone.brand),
                    chevron: true,
                    onTap: () => context.push(AppRoutes.notificationCenter),
                  ),
                ],
              ),
            ),

            VelixSection(
              title: 'Settings',
              padChild: false,
              child: VelixGroup(
                children: [
                  VelixRow(
                    icon: Icons.dark_mode_outlined,
                    title: 'Night mode',
                    trailing: Switch(
                      value: night,
                      onChanged: (on) =>
                          ref.read(appThemeModeProvider.notifier).state = on ? ThemeMode.dark : ThemeMode.light,
                    ),
                  ),
                  VelixRow(
                    icon: Icons.fingerprint_rounded,
                    title: 'Fingerprint sign-in',
                    subtitle: 'On this phone only',
                    trailing: Switch(value: _fingerprint, onChanged: (on) => _toggleFingerprint(user, on)),
                  ),
                ],
              ),
            ),

            VelixSection(
              title: 'Help',
              padChild: false,
              child: VelixGroup(
                children: [
                  VelixRow(
                      icon: Icons.help_outline_rounded,
                      title: 'Help and support',
                      onTap: () => context.push(AppRoutes.helpSupport)),
                  VelixRow(
                      icon: Icons.logout_rounded,
                      title: 'Sign out',
                      destructive: true,
                      chevron: false,
                      onTap: _signOut),
                ],
              ),
            ),
          ],
        ),
          ),
        ],
      ),
    );
  }
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet({required this.user});

  final UserModel user;

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.fullName);
  late final _phone = TextEditingController(text: widget.user.phone);
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final ok =
        await ref.read(userAuthProvider.notifier).updateProfile(fullName: _name.text.trim(), phone: _phone.text.trim());
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.pop(context);
      VelixToast.showSuccess(context, 'Your details are saved.');
    } else {
      VelixToast.showError(context, ref.read(userAuthProvider).error ?? "Couldn't save your details.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your details', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            VelixField(
              label: 'Full name',
              controller: _name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              validator: (v) => (v ?? '').trim().length < 2 ? 'Enter your name' : null,
            ),
            const SizedBox(height: 14),
            VelixField(
              label: 'Phone number',
              controller: _phone,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 10 ? 'Enter a phone number' : null,
            ),
            const SizedBox(height: 14),
            VelixField(
              label: 'Email',
              controller: TextEditingController(text: widget.user.email),
              enabled: false,
              helper: "Your email can't be changed here. Contact support if it needs to.",
            ),
            const SizedBox(height: 20),
            VelixButton('Save', busy: _saving, onPressed: _save),
            SizedBox(height: MediaQuery.paddingOf(context).bottom),
          ],
        ),
      ),
    );
  }
}
