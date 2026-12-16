// Bookings: the customer's booking tickets in three tabs: upcoming (anything still going),
// past trips, and the ones that didn't go ahead (cancelled, declined, expired), each saying why.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';
import '../../shared/booking_card.dart';

class MyBookingsScreen extends ConsumerWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(userAuthProvider);
    final bookingsAsync = ref.watch(userBookingsProvider);

    if (!auth.isAuthenticated) {
      return Scaffold(
        body: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const VelixHeaderBand('Bookings'),
              Expanded(
                child: Center(
                  child: VelixStatePanel(
                    icon: Icons.confirmation_number_outlined,
                    title: 'Sign in to see your bookings',
                    message: 'Your requests, payments and trips show here.',
                    action: 'Sign in',
                    onAction: () => context.push(AppRoutes.signIn),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final all = bookingsAsync.valueOrNull ?? const <BookingModel>[];
    final upcoming = all.where((b) => !b.status.isClosed).toList()..sort((a, b) => a.startDate.compareTo(b.startDate));
    final past = all.where((b) => b.status == BookingStatus.completed).toList()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));
    final other = all.where((b) => b.status.isClosed && b.status != BookingStatus.completed).toList()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));

    Widget list(List<BookingModel> items,
        {required String emptyTitle, required String emptyMessage, bool explore = false}) {
      if (bookingsAsync.isLoading && all.isEmpty) {
        return const Padding(padding: EdgeInsets.only(top: 16), child: VelixListSkeleton(rows: 3));
      }
      if (bookingsAsync.hasError && all.isEmpty) {
        return Center(
          child: VelixStatePanel.error(
            message: ApiClient.parseErrorMessage(bookingsAsync.error!),
            onRetry: () => ref.invalidate(userBookingsProvider),
          ),
        );
      }
      if (items.isEmpty) {
        return Center(
          child: VelixStatePanel(
            icon: Icons.confirmation_number_outlined,
            title: emptyTitle,
            message: emptyMessage,
            action: explore ? 'Find a car' : null,
            onAction: explore ? () => context.go(AppRoutes.home) : null,
          ),
        );
      }
      return RefreshIndicator(
        onRefresh: () async => ref.invalidate(userBookingsProvider),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => BookingCard(booking: items[i]),
        ),
      );
    }

    String tab(String label, int n) => n == 0 ? label : '$label  $n';

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: SafeArea(
          top: false,
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              VelixHeaderBand(
                'Bookings',
                bottom: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  padding: EdgeInsets.zero,
                  labelPadding: const EdgeInsets.only(right: 24),
                  tabs: [
                    Tab(text: tab('Upcoming', upcoming.length)),
                    Tab(text: tab('Past', past.length)),
                    Tab(text: tab("Didn't go ahead", other.length)),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    list(upcoming,
                        emptyTitle: 'No upcoming bookings',
                        emptyMessage: 'Find a car and send a request. Nothing is charged until the partner accepts.',
                        explore: true),
                    list(past,
                        emptyTitle: 'No trips yet', emptyMessage: 'Finished trips and their receipts show here.'),
                    list(other,
                        emptyTitle: 'Nothing here',
                        emptyMessage: 'Cancelled, declined and expired bookings show here, with the reason.'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
