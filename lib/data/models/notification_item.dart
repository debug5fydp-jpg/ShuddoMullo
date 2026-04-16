import 'package:cloud_firestore/cloud_firestore.dart';

enum AppNotificationType {
  newOrder,
  orderAccepted,
  orderRejected,
  orderCompleted,
  paymentReceived,
  priceAlert,
}

AppNotificationType notifTypeFrom(String? s) => switch (s) {
      'orderAccepted' => AppNotificationType.orderAccepted,
      'orderRejected' => AppNotificationType.orderRejected,
      'orderCompleted' => AppNotificationType.orderCompleted,
      'paymentReceived' => AppNotificationType.paymentReceived,
      'priceAlert' => AppNotificationType.priceAlert,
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
  });

  final String id;
  final String userId;
  final String title;
  final String body;
  final AppNotificationType type;
  final DateTime createdAt;
  final bool read;

  factory AppNotification.fromMap(String id, Map<String, dynamic> m) {
    return AppNotification(
      id: id,
      userId: m['userId'] as String? ?? '',
      title: m['title'] as String? ?? '',
      body: m['body'] as String? ?? '',
      type: notifTypeFrom(m['type'] as String?),
      createdAt:
          (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      read: m['read'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'title': title,
        'body': body,
        'type': type.name,
        'createdAt': Timestamp.fromDate(createdAt),
        'read': read,
      };
}
