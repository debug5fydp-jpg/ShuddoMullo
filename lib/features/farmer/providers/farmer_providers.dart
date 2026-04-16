import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/crop.dart';
import '../../../data/models/order.dart';
import '../../../data/services/providers.dart';

/// Stream of the current farmer's crops — powers the dashboard and the
/// price-info screen.
final farmerCropsProvider = StreamProvider.autoDispose<List<Crop>>((ref) {
  final me = ref.watch(currentUserProvider).valueOrNull;
  if (me == null) return const Stream.empty();
  return ref.watch(cropRepositoryProvider).watchByFarmer(me.uid);
});

/// Stream of orders where the current user is the farmer.
final farmerOrdersProvider =
    StreamProvider.autoDispose<List<PurchaseOrder>>((ref) {
  final me = ref.watch(currentUserProvider).valueOrNull;
  if (me == null) return const Stream.empty();
  return ref.watch(orderRepositoryProvider).watchForFarmer(me.uid);
});

/// Derived stat: count of orders still awaiting the farmer's decision.
final farmerPendingOrderCountProvider = Provider.autoDispose<int>((ref) {
  final orders = ref.watch(farmerOrdersProvider).valueOrNull ?? const [];
  return orders
      .where((o) =>
          o.status == OrderStatus.pending ||
          o.status == OrderStatus.discussion)
      .length;
});

/// Derived stat: sum of estimated profit across all active crops where
/// cost data has been entered. Shown on the dashboard stat card.
final farmerEstimatedProfitProvider = Provider.autoDispose<double>((ref) {
  final crops = ref.watch(farmerCropsProvider).valueOrNull ?? const [];
  double total = 0;
  for (final c in crops) {
    if (c.status == CropStatus.sold) continue;
    if (c.costPerKg <= 0) continue;
    final fair =
        (c.fairPriceLow + c.fairPriceHigh) / 2; // midpoint of fair range
    final perKg = fair - c.costPerKg;
    total += perKg * c.expectedYieldKg;
  }
  return total;
});
