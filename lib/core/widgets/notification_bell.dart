import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../utils/bn_numerals.dart';
import '../../features/notifications/providers/notification_providers.dart';

/// Top-bar notification bell used across every role shell. Taps route to
/// `/notifications` (the inbox) and the bell wears a small red badge with
/// the unread count — rendered in Bangla digits, capped at "৯+" when there
/// are more than nine unread items.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadNotificationCountProvider.select((v) => v));
    final hasUnread = count > 0;
    final label = count > 9 ? '৯+' : Bn.d(count);

    return Stack(
      alignment: Alignment.topRight,
      clipBehavior: Clip.none,
      children: [
        IconButton(
          icon: const Icon(
            Icons.notifications_none,
            color: AppColors.textPrimary,
          ),
          onPressed: () => context.push('/notifications'),
        ),
        if (hasUnread)
          Positioned(
            right: 6,
            top: 6,
            child: IgnorePointer(
              child: CircleAvatar(
                radius: 9,
                backgroundColor: AppColors.error,
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
