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
          // Filled bell when there are unread items, outlined when empty
          // — gives the admin a clear glanceable signal on top of the
          // numeric badge. Icon colour is deliberately unset so it
          // inherits the ambient IconTheme (white in the dark AppBar,
          // dark on cream profile/orders headers).
          icon: Icon(
            hasUnread ? Icons.notifications : Icons.notifications_none,
            size: 28,
          ),
          onPressed: () => context.push('/notifications'),
        ),
        if (hasUnread)
          Positioned(
            right: 4,
            top: 4,
            child: IgnorePointer(
              child: Container(
                constraints: const BoxConstraints(
                  minWidth: 20,
                  minHeight: 20,
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: BorderRadius.circular(10),
                  // White ring so the red pill pops against either a
                  // dark AppBar or a cream profile header.
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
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
