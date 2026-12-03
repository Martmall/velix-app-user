import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';
import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';

/// Launch screen: shows the logo, waits for the saved session to be restored, then opens the
/// app signed in (home) or goes to onboarding for a new or signed-out visitor.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _routed = false;

  @override
  void initState() {
    super.initState();
    _continue(minimumDelay: const Duration(seconds: 2));
  }

  Future<void> _continue({Duration minimumDelay = Duration.zero}) async {
    final notifier = ref.read(userAuthProvider.notifier);
    await Future.wait([Future<void>.delayed(minimumDelay), notifier.ready]);
    if (!mounted || _routed) return;
    _routed = true;
    final signedIn = ref.read(userAuthProvider).isAuthenticated;
    context.go(signedIn ? AppRoutes.home : AppRoutes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () => _continue(),
      child: Scaffold(
        body: SafeArea(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                const Spacer(),
                const VelixLogo(height: 72),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Text(
                    'Car rental in Lagos and Abuja',
                    style: text.labelMedium!.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
