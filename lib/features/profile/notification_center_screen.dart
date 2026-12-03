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

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'Just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    if (d.inDays < 7) return '${d.inDays} d ago';
    return '${t.day}/${t.month}/${t.year}';
  }

  Future<void> _open(BuildContext context, WidgetRef ref, NotificationModel n) async {
    if (!n.isRead) {
      ref
          .read(supportRepositoryProvider)
          .markNotificationRead(n.id)
          .then((_) => ref.invalidate(userNotificationsProvider))
          .ignore();
    }
    if (n.bookingId != null && n.bookingId!.isNotEmpty) {
      context.push(AppRoutes.bookingDetailFor(n.bookingId!));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(userNotificationsProvider);
    final items = [...?async.valueOrNull]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final unread = items.where((n) => !n.isRead).toList();
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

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
      body: async.isLoading && items.isEmpty
          ? const VelixListSkeleton(rows: 4)
          : async.hasError && items.isEmpty
              ? Center(
                  child: VelixStatePanel.error(
                    message: ApiClient.parseErrorMessage(async.error!),
                    onRetry: () => ref.invalidate(userNotificationsProvider),
                  ),
                )
              : items.isEmpty
                  ? const Center(
                      child: VelixStatePanel(
                        icon: Icons.notifications_none_rounded,
                        title: 'No notifications yet',
                        message:
                            "When a partner answers, a payment goes through or a refund is sent, you'll see it here.",
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () async => ref.invalidate(userNotificationsProvider),
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => Divider(height: 1, indent: 64, color: scheme.outlineVariant),
                        itemBuilder: (_, i) {
                          final n = items[i];
                          return InkWell(
                            onTap: () => _open(context, ref, n),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: n.isRead ? scheme.surfaceContainer : scheme.secondaryContainer,
                                      borderRadius: BorderRadius.circular(VelixRadius.strip),
                                    ),
                                    child: Icon(
                                      n.bookingId != null
                                          ? Icons.confirmation_number_outlined
                                          : Icons.notifications_none_rounded,
                                      size: 20,
                                      color: n.isRead ? scheme.onSurfaceVariant : scheme.onSecondaryContainer,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                n.title,
                                                style: text.titleSmall!.copyWith(
                                                    fontSize: 15,
                                                    fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(_ago(n.timestamp),
                                                style: text.labelMedium!.copyWith(color: scheme.onSurfaceVariant)),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(n.message,
                                            style: text.bodyMedium!.copyWith(color: scheme.onSurfaceVariant)),
                                      ],
                                    ),
                                  ),
                                  if (!n.isRead) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      margin: const EdgeInsets.only(top: 6),
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(color: scheme.secondary, shape: BoxShape.circle),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
