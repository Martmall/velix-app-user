// Help: answers to how Velix actually works, a message to support, a ticket, and the customer's
// tickets with their status.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';

const _faqs = [
  (
    'How does booking work?',
    'Choose your dates and send a request. The partner has a set time to accept. Once they do, you pay within the hold time shown and the booking is confirmed.',
  ),
  ('When am I charged?', 'Only when you pay, after the partner has accepted. Sending a request is free.'),
  (
    "What if the partner doesn't answer?",
    "The request expires on its own and you're not charged. You can request another car straight away."
  ),
  (
    'How do I cancel?',
    'Open the booking and tap Cancel. Before you confirm, you see exactly what you get back, which depends on how close to pickup you cancel.',
  ),
  (
    'When will I get my refund?',
    'Velix sends it to the card or account you paid with. Banks can take a few working days to show it.'
  ),
  ('What do I need at pickup?', "Your booking number (on the booking page) and your driver's licence."),
];

class HelpSupportScreen extends ConsumerWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tickets = ref.watch(userSupportTicketsProvider).valueOrNull ?? const <SupportTicketModel>[];
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: const VelixTopBar(title: 'Help and support'),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          VelixSection(
            title: 'Contact us',
            padChild: false,
            child: VelixGroup(
              children: [
                VelixRow(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'Message support',
                  subtitle: 'We usually reply within a few hours',
                  onTap: () => context.push(AppRoutes.liveChat),
                ),
                VelixRow(
                  icon: Icons.assignment_outlined,
                  title: 'Open a ticket',
                  subtitle: 'For a problem that needs looking into',
                  onTap: () => context.push(AppRoutes.submitTicket),
                ),
              ],
            ),
          ),
          if (tickets.isNotEmpty)
            VelixSection(
              title: 'Your tickets',
              padChild: false,
              child: VelixGroup(
                children: [
                  for (final t in tickets)
                    VelixRow(
                      title: t.subject,
                      subtitle: t.category,
                      trailing: VelixTag(
                        switch (t.status) {
                          TicketStatus.open => 'Open',
                          TicketStatus.inProgress => 'In progress',
                          TicketStatus.resolved => 'Resolved',
                          TicketStatus.closed => 'Closed',
                        },
                        tone: switch (t.status) {
                          TicketStatus.resolved => VelixTagTone.success,
                          TicketStatus.inProgress => VelixTagTone.brand,
                          _ => VelixTagTone.neutral,
                        },
                      ),
                    ),
                ],
              ),
            ),
          VelixSection(
            title: 'Common questions',
            padChild: false,
            child: VelixGroup(
              children: [
                for (final (q, a) in _faqs)
                  Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      title: Text(q, style: text.titleSmall!.copyWith(fontSize: 15)),
                      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      expandedAlignment: Alignment.centerLeft,
                      iconColor: scheme.onSurfaceVariant,
                      collapsedIconColor: scheme.onSurfaceVariant,
                      children: [Text(a, style: text.bodyMedium!.copyWith(color: scheme.onSurfaceVariant))],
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
