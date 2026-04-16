import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/trip.dart';

/// Buyer trips — planned pickup/delivery routes. One document per trip,
/// always owned by a single buyer. Admin reads are covered by the general
/// admin rule; day-to-day CRUD stays buyer-scoped.
class TripRepository {
  TripRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _trips =>
      _firestore.collection('trips');

  /// Streams all trips that belong to [buyerId], newest planned date first.
  Stream<List<Trip>> watchByBuyer(String buyerId) {
    return _trips
        .where('buyerId', isEqualTo: buyerId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => Trip.fromMap(d.id, d.data())).toList());
  }

  /// One-shot fetch for the edit-trip route, which only has the trip id
  /// from the URL and needs the full doc to populate the form.
  Future<Trip?> fetch(String tripId) async {
    final doc = await _trips.doc(tripId).get();
    return doc.exists ? Trip.fromMap(doc.id, doc.data()!) : null;
  }

  Future<Trip> create(Trip trip) async {
    final doc = await _trips.add(trip.toMap());
    // Echo the trip back with its newly-assigned Firestore id.
    return Trip.fromMap(doc.id, trip.toMap());
  }

  Future<void> update(Trip trip) async {
    await _trips.doc(trip.id).set(trip.toMap(), SetOptions(merge: true));
  }

  Future<void> delete(String tripId) async {
    await _trips.doc(tripId).delete();
  }
}
