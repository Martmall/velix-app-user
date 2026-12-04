// Notifications: what the server has told the customer (accepted, confirmed, refund sent...),
// newest first. Tapping one opens its booking and marks it read.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';

class NotificationCenterScreen extends ConsumerWidget {
  const NotificationCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(userNotificationsProvider);
    final unread = (async.valueOrNull ?? const <NotificationModel>[]).where((n) => !n.isRead).toList();
    return Scaffold(
      appBar: VelixTopBar(
        title: 'Notifications',
        actions: [
          if (unread.isNotEmpty)
            VelixButton.quiet('Mark all read', onPressed: () async {
              await ref.read(supportRepositoryProvider).markAllNotificationsRead(unread);
              ref.invalidate(userNotificationsProvider);
            }),
        ],
      ),
      body: VelixNotificationList(
        notifications: async,
        onRefresh: () async => ref.invalidate(userNotificationsProvider),
        emptyMessage: "When a partner answers, a payment goes through or a refund is sent, you'll see it here.",
        onOpen: (n) {
          if (!n.isRead) {
            ref.read(supportRepositoryProvider).markNotificationRead(n.id).then((_) => ref.invalidate(userNotificationsProvider)).ignore();
          }
          if (n.bookingId != null && n.bookingId!.isNotEmpty) context.push(AppRoutes.bookingDetailFor(n.bookingId!));
        },
      ),
    );
  }
}
