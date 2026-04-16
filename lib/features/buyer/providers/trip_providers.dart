import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/trip.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../data/services/providers.dart';

/// Trip repository — built from the shared Firestore singleton so it
/// participates in the same dependency graph as every other repository.
final tripRepositoryProvider = Provider<TripRepository>(
  (ref) => TripRepository(ref.watch(firestoreProvider)),
);

/// Signed-in buyer's trips, newest planned date first. Returns an empty
/// stream while auth is still resolving so screens can safely render.
final buyerTripsProvider = StreamProvider.autoDispose<List<Trip>>((ref) {
  final me = ref.watch(currentUserProvider).valueOrNull;
  if (me == null) return const Stream.empty();
  return ref.watch(tripRepositoryProvider).watchByBuyer(me.uid);
});
