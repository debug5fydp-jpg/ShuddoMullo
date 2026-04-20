import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/order.dart';
import '../models/notification_item.dart';
import '../services/notification_service.dart';
import 'user_repository.dart';

/// Orders / purchase requests. Writes go through here so we can fire the
/// corresponding in-app notification in the same flow (buyer sends request
/// → farmer gets "newOrder" notification; farmer accepts → buyer gets
/// "orderAccepted"; etc.).
class OrderRepository {
  OrderRepository(this._firestore, this._notifications, this._users);

  final FirebaseFirestore _firestore;
  final NotificationService _notifications;
  final UserRepository _users;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  Stream<List<PurchaseOrder>> watchForFarmer(String farmerId) {
    return _orders
        .where('farmerId', isEqualTo: farmerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => PurchaseOrder.fromMap(d.id, d.data()))
            .toList());
  }

  Stream<List<PurchaseOrder>> watchForBuyer(String buyerId) {
    return _orders
        .where('buyerId', isEqualTo: buyerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => PurchaseOrder.fromMap(d.id, d.data()))
            .toList());
  }

  Stream<List<PurchaseOrder>> watchAll() {
    return _orders
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => PurchaseOrder.fromMap(d.id, d.data()))
            .toList());
  }

  Future<PurchaseOrder?> fetch(String orderId) async {
    final doc = await _orders.doc(orderId).get();
    return doc.exists ? PurchaseOrder.fromMap(doc.id, doc.data()!) : null;
  }

  /// Live view of a single order — used by the detail screen so the
  /// status chip + paid badge refresh the moment Firestore changes
  /// (e.g. after a payment success flips `paid: true`).
  Stream<PurchaseOrder?> watchOne(String orderId) {
    return _orders.doc(orderId).snapshots().map(
          (doc) => doc.exists
              ? PurchaseOrder.fromMap(doc.id, doc.data()!)
              : null,
        );
  }

  Future<PurchaseOrder> create(PurchaseOrder order) async {
    final doc = await _orders.add(order.toMap());
    // Ping the farmer about the new request and deep-link to the
    // farmer-side order detail screen.
    await _notifications.push(
      userId: order.farmerId,
      title: 'নতুন অর্ডার অনুরোধ',
      body:
          '${order.buyerName} আপনার ${order.cropName} এর জন্য অর্ডার পাঠিয়েছেন।',
      type: AppNotificationType.newOrder,
      route: '/farmer/order/${doc.id}',
    );
    // Echo the order back with its newly-assigned Firestore id.
    return PurchaseOrder.fromMap(doc.id, order.toMap());
  }

  Future<void> updateStatus(PurchaseOrder order, OrderStatus next) async {
    await _orders.doc(order.id).set(
      {'status': next.name},
      SetOptions(merge: true),
    );
    final (title, body, type) = switch (next) {
      OrderStatus.accepted => (
          'অর্ডার গ্রহণ করা হয়েছে',
          '${order.farmerName} আপনার অর্ডার গ্রহণ করেছেন।',
          AppNotificationType.orderAccepted,
        ),
      OrderStatus.rejected => (
          'অর্ডার প্রত্যাখ্যান',
          '${order.farmerName} আপনার অর্ডার প্রত্যাখ্যান করেছেন।',
          AppNotificationType.orderRejected,
        ),
      // Farmer stamped "loaded" — buyer sees pickup done on their side.
      OrderStatus.pickup => (
          'অর্ডার লোড হয়েছে',
          '${order.farmerName} আপনার অর্ডার লোড করেছেন।',
          AppNotificationType.orderAccepted,
        ),
      // Trip started — buyer should expect delivery and will need to
      // confirm receipt once the goods arrive.
      OrderStatus.transport => (
          'ট্রিপ শুরু হয়েছে',
          '${order.farmerName} ট্রিপ শুরু করেছেন। পণ্য পেলে নিশ্চিত করুন।',
          AppNotificationType.orderAccepted,
        ),
      OrderStatus.completed => (
          'অর্ডার সম্পন্ন',
          'অর্ডার #${order.id.substring(0, 6)} সম্পন্ন হয়েছে।',
          AppNotificationType.orderCompleted,
        ),
      _ => (null, null, null),
    };
    if (title != null && body != null && type != null) {
      // Notify the opposite party and deep-link each recipient to their
      // own role-scoped order detail screen (farmers use /farmer/order/*,
      // buyers use /buyer/order/*). `completed` is buyer-triggered so
      // the farmer is the recipient there; every other status change in
      // this map is farmer-triggered and notifies the buyer.
      final recipient =
          next == OrderStatus.completed ? order.farmerId : order.buyerId;
      final rolePrefix =
          next == OrderStatus.completed ? '/farmer' : '/buyer';
      await _notifications.push(
        userId: recipient,
        title: title,
        body: body,
        type: type,
        route: '$rolePrefix/order/${order.id}',
      );

      // Completed orders also get fanned out to every admin so the
      // platform oversight feed sees the transaction close. Wrapped in
      // try/catch so one broken fan-out doesn't roll back the status
      // write — the status update has already landed in Firestore by
      // this point.
      if (next == OrderStatus.completed) {
        try {
          final adminUids = await _users.fetchAdminUids();
          for (final adminUid in adminUids) {
            await _notifications.push(
              userId: adminUid,
              title: 'অর্ডার সম্পন্ন',
              body:
                  '${order.cropName} — অর্ডার #${order.id.substring(0, 6)} সম্পন্ন হয়েছে।',
              type: AppNotificationType.orderCompleted,
              route: '/admin/users/${order.buyerId}',
            );
          }
        } on Object catch (_) {
          // Non-fatal — the primary farmer notification already went out.
        }
      }
    }

    // Keep the buyer/farmer profile counters fresh whenever an order
    // lands in a terminal state. totalOrders counts completions,
    // successRate = completed / (completed + rejected) so both parties
    // show meaningful stats on their profile + admin detail screens.
    if (next == OrderStatus.completed || next == OrderStatus.rejected) {
      await Future.wait([
        _refreshOrderStats(order.buyerId),
        _refreshOrderStats(order.farmerId),
      ]);
    }
  }

  /// Recomputes `totalOrders` + `successRate` for a single user by
  /// counting their completed and rejected orders across both buyer and
  /// farmer sides. Fire-and-forget: wrapped in its own try so one
  /// failed recompute doesn't roll back the status update or the
  /// notifications that already went out.
  Future<void> _refreshOrderStats(String userId) async {
    try {
      final byBuyer =
          await _orders.where('buyerId', isEqualTo: userId).get();
      final byFarmer =
          await _orders.where('farmerId', isEqualTo: userId).get();
      // Dedup by doc id — no order has the same user as both sides
      // today, but belt-and-braces in case that assumption changes.
      final seen = <String>{};
      var completed = 0;
      var rejected = 0;
      for (final doc in [...byBuyer.docs, ...byFarmer.docs]) {
        if (!seen.add(doc.id)) continue;
        final status = doc.data()['status'] as String? ?? '';
        if (status == OrderStatus.completed.name) {
          completed += 1;
        } else if (status == OrderStatus.rejected.name) {
          rejected += 1;
        }
      }
      final considered = completed + rejected;
      final successRate = considered == 0
          ? 0
          : ((completed / considered) * 100).round();
      await _firestore.collection('users').doc(userId).set(
        {'totalOrders': completed, 'successRate': successRate},
        SetOptions(merge: true),
      );
    } on Object catch (_) {
      // Stats are cosmetic — don't bubble the failure up.
    }
  }

  Future<void> delete(String orderId) async {
    await _orders.doc(orderId).delete();
  }
}

