import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/notification_item.dart';
import '../../../data/services/providers.dart';

/// The signed-in user's notification feed, newest-first. Backed by
/// `NotificationService.watchFor`, which hits the `notifications`
/// collection filtered by `userId` and ordered by `createdAt desc`.
///
/// Emits an empty list when signed out so list views can render a
/// friendly empty state instead of spinning forever.
final myNotificationsProvider =
    StreamProvider.autoDispose<List<AppNotification>>((ref) {
  final me = ref.watch(currentUserProvider).valueOrNull;
  if (me == null) return Stream.value(const <AppNotification>[]);
  return ref.watch(notificationServiceProvider).watchFor(me.uid);
});

/// Count of unread notifications for the current user — handy if the
/// drawer bell icon wants to show a badge without subscribing to the
/// whole list a second time.
final unreadNotificationCountProvider = Provider.autoDispose<int>((ref) {
  final list = ref.watch(myNotificationsProvider).valueOrNull ?? const [];
  return list.where((n) => !n.read).length;
});
