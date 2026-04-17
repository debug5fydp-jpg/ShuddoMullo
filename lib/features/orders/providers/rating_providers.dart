import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/rating_repository.dart';
import '../../../data/services/providers.dart';

/// Rating repository — built from the shared Firestore singleton so it
/// plugs into the same DI graph as every other repository.
final ratingRepositoryProvider = Provider<RatingRepository>(
  (ref) => RatingRepository(ref.watch(firestoreProvider)),
);

/// Whether the given rater has already rated the counter-party on a
/// specific order. Family key is `(orderId, raterId)` so the same screen
/// can check multiple orders without collisions.
final hasRatedProvider =
    FutureProvider.family<bool, ({String orderId, String raterId})>(
  (ref, key) {
    return ref
        .watch(ratingRepositoryProvider)
        .hasRated(key.orderId, key.raterId);
  },
);
