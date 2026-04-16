import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/crop.dart';
import '../../../data/models/order.dart';
import '../../../data/services/providers.dart';

/// Buyer's own order list — watched on the dashboard, orders tab, and
/// trips tab (all three derive different slices from this single stream).
final buyerOrdersProvider =
    StreamProvider.autoDispose<List<PurchaseOrder>>((ref) {
  final me = ref.watch(currentUserProvider).valueOrNull;
  if (me == null) return const Stream.empty();
  return ref.watch(orderRepositoryProvider).watchForBuyer(me.uid);
});

/// Marketplace listings — all active crops from farmers, used on the
/// browse screen.
final marketplaceProvider = StreamProvider.autoDispose<List<Crop>>((ref) {
  return ref.watch(cropRepositoryProvider).watchMarketplace(limit: 50);
});

/// Stats computed from today's orders — used by the dashboard tiles
/// (today's orders / in-transport / completed / today's income).
final buyerDashboardStatsProvider =
    Provider.autoDispose<_BuyerStats>((ref) {
  final orders = ref.watch(buyerOrdersProvider).valueOrNull ?? const [];
  final today = DateTime.now();
  bool isToday(DateTime d) =>
      d.year == today.year && d.month == today.month && d.day == today.day;

  final todayOrders = orders.where((o) => isToday(o.createdAt)).length;
  final transport = orders
      .where((o) =>
          o.status == OrderStatus.transport ||
          o.status == OrderStatus.pickup)
      .length;
  final completed = orders
      .where((o) =>
          o.status == OrderStatus.completed && isToday(o.createdAt))
      .length;
  final income = orders
      .where((o) =>
          o.status == OrderStatus.completed && isToday(o.createdAt))
      .fold<double>(0, (s, o) => s + o.totalAmount);

  return _BuyerStats(
    todayOrders: todayOrders,
    inTransport: transport,
    completed: completed,
    todayIncome: income,
  );
});

class _BuyerStats {
  const _BuyerStats({
    required this.todayOrders,
    required this.inTransport,
    required this.completed,
    required this.todayIncome,
  });
  final int todayOrders;
  final int inTransport;
  final int completed;
  final double todayIncome;
}

/// Read-only re-export so screens don't have to import the private class.
typedef BuyerStats = _BuyerStats;
