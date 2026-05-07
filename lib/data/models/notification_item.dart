import 'package:cloud_firestore/cloud_firestore.dart';

enum AppNotificationType {
  newOrder,
  orderAccepted,
  orderRejected,
  orderCompleted,
  paymentReceived,
  priceAlert,
  nidReview,
  supportMessage,
}

AppNotificationType notifTypeFrom(String? s) => switch (s) {
  'orderAccepted' => AppNotificationType.orderAccepted,
  'orderRejected' => AppNotificationType.orderRejected,
  'orderCompleted' => AppNotificationType.orderCompleted,
  'paymentReceived' => AppNotificationType.paymentReceived,
  'priceAlert' => AppNotificationType.priceAlert,
  'nidReview' => AppNotificationType.nidReview,
  'supportMessage' => AppNotificationType.supportMessage,
  _ => AppNotificationType.newOrder,
};

class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.read = false,
    this.route,
  });

  final String id;
  final String userId;
  final String title;
  final String body;
  final AppNotificationType type;
  final DateTime createdAt;
  final bool read;

  /// Optional deep-link target. When a notification has this set, tapping
  /// the tile navigates to the given go_router path (e.g.
  /// `/farmer/order/abc123`) after marking as read. Older notifications
  /// written before this field existed will have `route == null` and
  /// simply mark-as-read without navigating.
  final String? route;

  factory AppNotification.fromMap(String id, Map<String, dynamic> m) {
    return AppNotification(
      id: id,
      userId: m['userId'] as String? ?? '',
      title: m['title'] as String? ?? '',
      body: m['body'] as String? ?? '',
      type: notifTypeFrom(m['type'] as String?),
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      read: m['read'] as bool? ?? false,
      route: m['route'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'title': title,
    'body': body,
    'type': type.name,
    'createdAt': Timestamp.fromDate(createdAt),
    'read': read,
    if (route != null) 'route': route,
  };
}
