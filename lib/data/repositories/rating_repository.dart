import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/rating.dart';

/// Post-order peer ratings. A rating document always references the order
/// it came from plus both parties; the ratee's rolling average + count on
/// `users/{rateeId}` is bumped atomically in the same Firestore
/// transaction so the profile fields can never drift out of sync.
class RatingRepository {
  RatingRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _ratings =>
      _firestore.collection('ratings');
  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  /// Writes the rating and recomputes the ratee's rolling average in a
  /// single transaction. The new average is:
  ///   (currentRating * ratingCount + stars) / (ratingCount + 1)
  /// `ratingCount` defaults to 0 if missing (older profiles).
  Future<Rating> create(Rating rating) async {
    final ratingRef = _ratings.doc();
    final userRef = _users.doc(rating.rateeId);

    await _firestore.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      final data = userSnap.data() ?? const <String, dynamic>{};
      final currentRating = (data['rating'] as num?)?.toDouble() ?? 0.0;
      final currentCount = (data['ratingCount'] as num?)?.toInt() ?? 0;

      final newCount = currentCount + 1;
      final newAverage =
          (currentRating * currentCount + rating.stars) / newCount;

      tx.set(ratingRef, rating.toMap());
      tx.set(
        userRef,
        {'rating': newAverage, 'ratingCount': newCount},
        SetOptions(merge: true),
      );
    });

    return Rating.fromMap(ratingRef.id, rating.toMap());
  }

  /// Whether [raterId] has already rated their counterparty on this
  /// [orderId]. Used to gate the "Rate order" CTA.
  Future<bool> hasRated(String orderId, String raterId) async {
    final snap = await _ratings
        .where('orderId', isEqualTo: orderId)
        .where('raterId', isEqualTo: raterId)
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  /// All ratings tied to one order — at most two (one per direction).
  /// Used if either party wants to see both sides of the exchange.
  Future<List<Rating>> getByOrder(String orderId) async {
    final snap =
        await _ratings.where('orderId', isEqualTo: orderId).get();
    return snap.docs.map((d) => Rating.fromMap(d.id, d.data())).toList();
  }
}
