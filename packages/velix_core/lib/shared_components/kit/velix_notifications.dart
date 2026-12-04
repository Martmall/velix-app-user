import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/notification_model.dart';
import '../../network/api_client.dart';
import '../../theme/app_theme.dart';
import 'velix_states.dart';

/// "12 min ago", "3 h ago", "2 d ago", then the date.
String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  if (d.inDays < 7) return '${d.inDays} d ago';
  return '${t.day}/${t.month}/${t.year}';
}

/// The notifications list both apps use: newest first, unread ones marked, loading, error and
/// empty states. Each app supplies what tapping one does.
class VelixNotificationList extends StatelessWidget {
  const VelixNotificationList({super.key, required this.notifications, required this.onRefresh, required this.onOpen, required this.emptyMessage});

  final AsyncValue<List<NotificationModel>> notifications;
  final Future<void> Function() onRefresh;
  final void Function(NotificationModel n) onOpen;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final items = [...?notifications.valueOrNull]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    if (notifications.isLoading && items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (notifications.hasError && items.isEmpty) {
      return Center(child: VelixStatePanel.error(message: ApiClient.parseErrorMessage(notifications.error!), onRetry: onRefresh));
    }
    if (items.isEmpty) {
      return Center(child: VelixStatePanel(icon: Icons.notifications_none_rounded, title: 'No notifications yet', message: emptyMessage));
    }
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: items.length,
        separatorBuilder: (_, __) => Divider(height: 1, indent: 64, color: scheme.outlineVariant),
        itemBuilder: (_, i) {
          final n = items[i];
          return InkWell(
            onTap: () => onOpen(n),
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
                      n.bookingId != null ? Icons.confirmation_number_outlined : Icons.notifications_none_rounded,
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
                              child: Text(n.title, style: text.titleSmall!.copyWith(fontSize: 15, fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800)),
                            ),
                            const SizedBox(width: 8),
                            Text(timeAgo(n.timestamp), style: text.labelMedium!.copyWith(color: scheme.onSurfaceVariant)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(n.message, style: text.bodyMedium!.copyWith(color: scheme.onSurfaceVariant)),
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
    );
  }
}

/// A round bell button with an unread count ("3", "9+") in a copper pill.
class VelixBellButton extends StatelessWidget {
  const VelixBellButton({super.key, required this.unread, required this.onPressed, this.onPhoto = false});

  final int unread;
  final VoidCallback onPressed;
  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: unread == 0 ? 'Notifications' : 'Notifications, $unread unread',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: onPhoto ? VelixPalette.paper.withValues(alpha: 0.92) : scheme.surfaceContainerLowest,
            shape: CircleBorder(side: onPhoto ? BorderSide.none : BorderSide(color: scheme.outlineVariant)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(unread > 0 ? Icons.notifications_rounded : Icons.notifications_none_rounded, size: 22, color: onPhoto ? VelixPalette.ink : scheme.onSurface),
              ),
            ),
          ),
          if (unread > 0)
            Positioned(
              right: -2,
              top: -2,
              child: IgnorePointer(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: scheme.secondary,
                    borderRadius: BorderRadius.circular(VelixRadius.full),
                    border: Border.all(color: onPhoto ? VelixPalette.paper : scheme.surface, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Text(unread > 9 ? '9+' : '$unread', style: text.labelSmall!.copyWith(color: scheme.onSecondary, fontWeight: FontWeight.w800, fontSize: 10)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
