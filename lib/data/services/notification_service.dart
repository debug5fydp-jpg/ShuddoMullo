import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../models/notification_item.dart';

/// Lightweight notification pipeline for the thesis demo.
///
/// There is no cloud-function backend in the demo, so notifications are
/// primarily in-app: we write a document to the `notifications` collection
/// and the recipient's device subscribes to a stream of their own docs.
///
/// Firebase Cloud Messaging is wired up so push notifications can be
/// delivered from the Firebase console for demo purposes (e.g. supervisor
/// triggers a "new order" push from the console during presentation).
class NotificationService {
  NotificationService(this._firestore, this._messaging);

  final FirebaseFirestore _firestore;
  final FirebaseMessaging _messaging;

  Future<void> init() async {
    // Ask the user for notification permission on first launch. Android 13+
    // requires runtime permission; older versions grant by default.
    await _messaging.requestPermission();

    // Each user subscribes to a topic named after their uid once signed in
    // (done from the auth controller). The token is available via
    // `_messaging.getToken()` for per-device targeting if needed.
  }

  Future<void> subscribeForUser(String uid) async {
    // FCM topic subscriptions aren't supported in the web SDK — web push
    // uses per-device tokens instead. Skip silently so signin/signout
    // don't blow up on the web build.
    if (kIsWeb) return;
    await _messaging.subscribeToTopic('user_$uid');
  }

  Future<void> unsubscribeForUser(String uid) async {
    if (kIsWeb) return;
    await _messaging.unsubscribeFromTopic('user_$uid');
  }

  /// Persist an in-app notification. The recipient's list view streams
  /// this collection in real-time.
  ///
  /// [route] is an optional go_router path the inbox tile deep-links to
  /// on tap (e.g. `/farmer/order/abc123`). Omit for notifications that
  /// don't have a meaningful target screen.
  Future<void> push({
    required String userId,
    required String title,
    required String body,
    required AppNotificationType type,
    String? route,
  }) async {
    await _firestore.collection('notifications').add({
      'userId': userId,
      'title': title,
      'body': body,
      'type': type.name,
      'createdAt': Timestamp.fromDate(DateTime.now()),
      'read': false,
      if (route != null) 'route': route,
    });
  }

  Stream<List<AppNotification>> watchFor(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => AppNotification.fromMap(d.id, d.data()))
            .toList());
  }

  Future<void> markRead(String notifId) async {
    await _firestore
        .collection('notifications')
        .doc(notifId)
        .set({'read': true}, SetOptions(merge: true));
  }
}
