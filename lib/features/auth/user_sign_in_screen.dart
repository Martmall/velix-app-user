import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';
import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';

class UserSignInScreen extends ConsumerStatefulWidget {
  const UserSignInScreen({super.key});

  @override
  ConsumerState<UserSignInScreen> createState() => _UserSignInScreenState();
}

class _UserSignInScreenState extends ConsumerState<UserSignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _biometricsEnabled = false;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final enabled = await BiometricAuthService.isBiometricEnabled();
    final enrolledEmail = await BiometricAuthService.getEnrolledUserEmail();
    if (mounted) {
      setState(() {
        _biometricsEnabled = enabled && enrolledEmail != null && enrolledEmail.isNotEmpty;
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final email = _emailController.text.trim();
    final notifier = ref.read(userAuthProvider.notifier);
    final ok = await notifier.signIn(email, _passwordController.text);
    if (!mounted) return;
    setState(() => _isLoading = false);
    final state = ref.read(userAuthProvider);
    if (ok) {
      VelixToast.showSuccess(context, 'Welcome back, ${state.user?.fullName ?? ''}!');
      context.go(AppRoutes.home);
      return;
    }
    final error = state.error ?? 'Invalid email or password.';
    VelixToast.showError(context, error);
    // Registered but never confirmed the emailed code: send a fresh one and go confirm it.
    if (error.toLowerCase().contains('verify your email')) {
      await notifier.resendVerificationEmail(email);
      if (mounted) context.push(AppRoutes.otpVerification, extra: email);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() => _isLoading = true);
    final ok = await ref.read(userAuthProvider.notifier).signInWithGoogle();
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (ok) {
      context.go(AppRoutes.home);
    } else {
      VelixToast.showError(context, ref.read(userAuthProvider).error ?? 'Google sign-in failed.');
    }
  }

  Future<void> _handleBiometricSignIn() async {
    final isEnabled = await BiometricAuthService.isBiometricEnabled();
    final enrolledEmail = await BiometricAuthService.getEnrolledUserEmail();
    final enrolledName = await BiometricAuthService.getEnrolledUserName();

    if (!mounted) return;

    if (!isEnabled || enrolledEmail == null || enrolledEmail.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fingerprint sign-in is off on this phone. Sign in with your password, then turn it on in Account.'),
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    final success = await BiometricAuthService.authenticate(
      context: context,
      title: 'Sign in with your fingerprint',
      localizedReason: 'Sign in as $enrolledEmail',
      actionName: 'Sign in as ${enrolledName ?? enrolledEmail}',
    );

    if (!success || !mounted) return;

    // Biometrics only unlock a session already stored on this device; they never stand in for
    // the password. No stored (or a revoked) session means a normal sign-in is needed.
    await ref.read(userAuthProvider.notifier).refreshUser();
    if (!mounted) return;
    final user = ref.read(userAuthProvider).user;
    if (user != null && user.email.toLowerCase() == enrolledEmail.toLowerCase()) {
      context.go(AppRoutes.home);
    } else {
      VelixToast.showInfo(context, 'Your session has expired. Please sign in with your password.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: VelixTopBar(onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.onboarding)),
      bottomNavigationBar: VelixDock(child: VelixButton('Sign in', busy: _isLoading, onPressed: _submit)),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              const VelixPageTitle('Welcome back', subtitle: 'Sign in to request cars and see your bookings.', padding: EdgeInsets.only(bottom: 24)),
              VelixField(
                label: 'Email',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: (v) => (v ?? '').trim().contains('@') ? null : 'Enter your email',
              ),
              const SizedBox(height: 16),
              VelixField(
                label: 'Password',
                controller: _passwordController,
                password: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _submit(),
                validator: (v) => (v ?? '').isEmpty ? 'Enter your password' : null,
              ),
              if (_biometricsEnabled) ...[
                const SizedBox(height: 16),
                VelixButton.outlined('Use fingerprint', icon: Icons.fingerprint_rounded, onPressed: _isLoading ? null : _handleBiometricSignIn),
              ],
              const SizedBox(height: 24),
              const VelixOrDivider('or'),
              const SizedBox(height: 16),
              VelixButton.outlined('Continue with Google', onPressed: _isLoading ? null : _googleSignIn),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('New to Velix?', style: text.bodyMedium!.copyWith(color: scheme.onSurfaceVariant)),
                  VelixButton.quiet('Create an account', onPressed: () => context.pushReplacement(AppRoutes.createAccount)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
