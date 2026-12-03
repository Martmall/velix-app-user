// First run: what Velix is in three short panels (verified partners, the partner confirms
// before you pay, the booking is your claim ticket), then create an account, sign in, or look
// around as a guest.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';

class UserOnboardingScreen extends StatefulWidget {
  const UserOnboardingScreen({super.key});

  @override
  State<UserOnboardingScreen> createState() => _UserOnboardingScreenState();
}

class _UserOnboardingScreenState extends State<UserOnboardingScreen> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final panels = <(String, String, Widget)>[
      (
        'Cars from verified partners',
        'Rent from car owners and fleets in Lagos and Abuja that Velix has checked.',
        const _PhotoPanel(),
      ),
      (
        'Nothing is charged until they say yes',
        'Send a request with your dates. You pay only once the partner accepts.',
        const _StepsPanel(),
      ),
      (
        'Your booking is your claim ticket',
        'Show your booking number at pickup. The partner checks it and hands you the keys.',
        const _TicketPanel(),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Padding(padding: EdgeInsets.only(top: 16, bottom: 8), child: VelixLogo(height: 44)),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: panels.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final (title, body, visual) = panels[i];
                  return ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    children: [
                      SizedBox(height: 280, child: visual),
                      const SizedBox(height: 24),
                      Text(title, style: text.headlineSmall),
                      const SizedBox(height: 8),
                      Text(body, style: text.bodyLarge!.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < panels.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? scheme.secondary : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(VelixRadius.full),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Column(
                children: [
                  VelixButton('Create an account', onPressed: () => context.push(AppRoutes.createAccount)),
                  const SizedBox(height: 10),
                  VelixButton.outlined('Sign in', onPressed: () => context.push(AppRoutes.signIn)),
                  VelixButton.quiet('Look around first', onPressed: () => context.go(AppRoutes.home)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoPanel extends StatelessWidget {
  const _PhotoPanel();

  @override
  Widget build(BuildContext context) => const CarPhoto('assets/images/range_rover_sunset.jpg', radius: VelixRadius.card, width: double.infinity);
}

class _StepsPanel extends StatelessWidget {
  const _StepsPanel();

  @override
  Widget build(BuildContext context) => const Center(
        child: StepList([
          ('You send a request', 'Free', TicketStep.done),
          ('The partner accepts', 'They have a set time to answer', TicketStep.current),
          ('You pay to confirm', 'The car is held for you', TicketStep.upcoming),
        ]),
      );
}

class _TicketPanel extends StatelessWidget {
  const _TicketPanel();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: ClaimTicket(
        lifted: true,
        children: [
          TicketSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Toyota Camry 2023', style: text.titleLarge),
                const SizedBox(height: 4),
                Text('Fri 12 Dec, 10:00 · Lekki Phase 1', style: text.bodySmall),
                const SizedBox(height: 10),
                const ClaimNumberTag('BK-7LVXAT'),
              ],
            ),
          ),
          const TicketPerforation(),
          const TicketSection(child: TicketFacts([('Pickup', 'Show this number'), ('Status', 'Confirmed')])),
        ],
      ),
    );
  }
}
