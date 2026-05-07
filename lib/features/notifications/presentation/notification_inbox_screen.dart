import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../data/models/notification_item.dart';
import '../../../data/services/providers.dart';
import '../providers/notification_providers.dart';

/// Notification inbox — destination for the drawer/bell icon. Streams
/// the current user's `notifications` collection newest-first, shows an
/// unread dot on each tile, and marks items read on tap.
class NotificationInboxScreen extends ConsumerWidget {
  const NotificationInboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myNotificationsProvider);
    final items = async.valueOrNull ?? const <AppNotification>[];
    final hasUnread = items.any((n) => !n.read);

    return AppScaffold(
      title: S.notifications,
      scrollable: false,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      actions: [
        IconButton(
          tooltip: tr('সব পড়া হিসেবে চিহ্নিত করুন', 'Mark all as read'),
          // Greyed out while there's nothing unread — still tappable so
          // screen-readers can announce the label.
          icon: Icon(Icons.done_all, color: hasUnread ? null : Colors.white54),
          onPressed: hasUnread
              ? () async {
                  // No batch helper on the service — just iterate the
                  // unread items and fire `markRead` for each. 50-doc
                  // cap on the stream keeps this bounded.
                  final unread = items.where((n) => !n.read).toList();
                  final service = ref.read(notificationServiceProvider);
                  for (final n in unread) {
                    await service.markRead(n.id);
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          tr('সব পড়া হিসেবে চিহ্নিত', 'All marked as read'),
                        ),
                      ),
                    );
                  }
                }
              : null,
        ),
      ],
      child: async.when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(40),
            child: CircularProgressIndicator(),
          ),
        ),
        error: (_, __) => _EmptyState(text: S.somethingWrong),
        data: (items) {
          if (items.isEmpty) {
            return _EmptyState(text: S.noNotifications);
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _NotificationTile(item: items[i]),
          );
        },
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({required this.item});
  final AppNotification item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUnread = !item.read;
    final typeStyle = _styleFor(item.type);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          if (!item.read) {
            await ref.read(notificationServiceProvider).markRead(item.id);
          }
          // Deep-link to the notification's target when it has one.
          // Old notifications (written before the `route` field existed)
          // leave this null and fall through to a plain mark-as-read.
          final target = item.route;
          if (target != null && target.isNotEmpty && context.mounted) {
            context.push(target);
          }
        },
        // Outer: rounded container with a uniform border. A non-uniform
        // border (4 px accent left + 1 px grey elsewhere) cannot coexist
        // with `borderRadius` — Flutter throws "borderRadius can only be
        // given on borders with uniform colors" at paint time. Instead,
        // stretch a colored strip inside the first Row slot to mark
        // unread items, matching the farmer-orders card pattern.
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isUnread)
                  Container(
                    width: 4,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(16),
                        bottomLeft: Radius.circular(16),
                      ),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Round icon chip coloured by notification type.
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: typeStyle.bg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            typeStyle.icon,
                            color: typeStyle.fg,
                            size: 22,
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
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: isUnread
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (isUnread) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: AppColors.accent,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.body,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                timeAgoBn(item.createdAt),
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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

/// Colour + icon preset per notification type — mirrors the status
/// palette on the order cards so buyers see a consistent language.
class _TypeStyle {
  const _TypeStyle(this.icon, this.fg, this.bg);
  final IconData icon;
  final Color fg;
  final Color bg;
}

_TypeStyle _styleFor(AppNotificationType type) {
  switch (type) {
    case AppNotificationType.newOrder:
      return const _TypeStyle(
        Icons.shopping_bag_outlined,
        AppColors.statBlue,
        AppColors.statBlueBg,
      );
    case AppNotificationType.orderAccepted:
      return const _TypeStyle(
        Icons.check_circle_outline,
        AppColors.statusCompleted,
        AppColors.statusCompletedBg,
      );
    case AppNotificationType.orderRejected:
      return const _TypeStyle(
        Icons.cancel_outlined,
        AppColors.statusRejected,
        AppColors.statusRejectedBg,
      );
    case AppNotificationType.orderCompleted:
      return const _TypeStyle(
        Icons.local_shipping_outlined,
        AppColors.statGreen,
        AppColors.statGreenBg,
      );
    case AppNotificationType.paymentReceived:
      return const _TypeStyle(
        Icons.payments_outlined,
        AppColors.statPurple,
        AppColors.statPurpleBg,
      );
    case AppNotificationType.priceAlert:
      return const _TypeStyle(
        Icons.trending_up,
        AppColors.statOrange,
        AppColors.statOrangeBg,
      );
    case AppNotificationType.nidReview:
      return const _TypeStyle(
        Icons.badge_outlined,
        AppColors.statBlue,
        AppColors.statBlueBg,
      );
    case AppNotificationType.supportMessage:
      return const _TypeStyle(
        Icons.support_agent,
        AppColors.accent,
        AppColors.accentBg,
      );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.notifications_none,
              size: 64,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 12),
            Text(
              text,
              style: const TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
