import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/crop.dart';
import '../../../data/models/order.dart';
import '../../../data/models/transaction.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/services/providers.dart';

/// Admin-scoped Riverpod providers. Kept here (instead of inside
/// `lib/data/services/providers.dart`) so admin-only wiring doesn't leak
/// into the farmer/buyer shells. Each stream re-uses the repositories
/// declared in the root providers file.
///
/// All providers are `autoDispose` — they only stay alive while an admin
/// screen is mounted, which matters for the dashboard charts that subscribe
/// to three Firestore streams at once.

/// All users (capped at 200 — matches `UserRepository.watchAll`). Used on
/// the dashboard counts and on the users screen.
final adminUsersStreamProvider =
    StreamProvider.autoDispose<List<UserProfile>>((ref) {
  return ref.watch(userRepositoryProvider).watchAll();
});

/// All orders — needed for dashboard counts + the transactions drill-down
/// when we need to resolve the order referenced by a transaction.
final adminOrdersStreamProvider = StreamProvider.autoDispose((ref) {
  return ref.watch(orderRepositoryProvider).watchAll();
});

/// Active marketplace crops (limit 200). Feeds both the listings table and
/// the "crops per week" bar chart on the dashboard.
final adminCropsStreamProvider = StreamProvider.autoDispose<List<Crop>>((ref) {
  return ref.watch(cropRepositoryProvider).watchMarketplace(limit: 200);
});

/// All transactions — feeds the pie + line charts, the transactions list,
/// and the transaction-detail screen.
final adminTransactionsStreamProvider =
    StreamProvider.autoDispose<List<PaymentTransaction>>((ref) {
  return ref.watch(transactionRepositoryProvider).watchAll();
});

/// One-shot fetch of a single crop for the listing detail screen.
final adminCropProvider =
    FutureProvider.autoDispose.family<Crop?, String>((ref, cropId) {
  return ref.watch(cropRepositoryProvider).fetch(cropId);
});

/// One-shot fetch of a user profile (used to show farmer + buyer names on
/// the transaction detail screen without re-scanning the users stream).
final adminUserProvider =
    FutureProvider.autoDispose.family<UserProfile?, String>((ref, uid) {
  if (uid.isEmpty) return Future.value(null);
  return ref.watch(userRepositoryProvider).fetch(uid);
});

/// Look up a single transaction by its Firestore document id. We filter the
/// already-loaded `adminTransactionsStreamProvider` instead of querying
/// Firestore again — the admin panel always lands on the list first.
final adminTransactionProvider =
    Provider.autoDispose.family<PaymentTransaction?, String>((ref, txId) {
  final txs = ref.watch(adminTransactionsStreamProvider).valueOrNull ??
      const <PaymentTransaction>[];
  for (final t in txs) {
    if (t.id == txId) return t;
  }
  return null;
});

/// Bucket of data used by the dashboard bar chart — count of crops created
/// in each of the last 8 weeks (week 0 = current week, week 7 = oldest).
/// Returns a list of 8 ints ordered from oldest → newest for easy rendering.
List<int> cropsPerWeek(List<Crop> crops, {int weeks = 8}) {
  final now = DateTime.now();
  // Start of today (UTC-agnostic, local time).
  final today = DateTime(now.year, now.month, now.day);
  // The current week's start = Monday.
  final currentWeekStart =
      today.subtract(Duration(days: (today.weekday - 1)));
  final buckets = List<int>.filled(weeks, 0);
  for (final c in crops) {
    final diffDays = currentWeekStart.difference(
            DateTime(c.createdAt.year, c.createdAt.month, c.createdAt.day))
        .inDays;
    // `diffDays` is negative if the crop is in the current week, positive
    // for older weeks. We want index 0 = oldest, weeks-1 = current.
    final weeksBack = (diffDays / 7).floor();
    if (weeksBack < 0) {
      // Created this week or slightly in the future (shouldn't happen).
      buckets[weeks - 1]++;
    } else if (weeksBack < weeks) {
      buckets[weeks - 1 - weeksBack]++;
    }
  }
  return buckets;
}

/// Payment method → total-amount split for the pie chart.
Map<PaymentMethod, double> transactionsByMethod(
    List<PaymentTransaction> txs) {
  final map = <PaymentMethod, double>{
    PaymentMethod.bkash: 0,
    PaymentMethod.nagad: 0,
    PaymentMethod.sslcommerz: 0,
  };
  for (final t in txs) {
    map[t.method] = (map[t.method] ?? 0) + t.amount;
  }
  return map;
}

/// Daily totals (in taka) over the last [days] days, oldest first. Each
/// entry is [day-start DateTime, total-amount]. Used by the line chart.
List<({DateTime day, double total})> dailyTotals(
    List<PaymentTransaction> txs,
    {int days = 14}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final bucketKey = <DateTime, double>{};
  for (var i = days - 1; i >= 0; i--) {
    bucketKey[today.subtract(Duration(days: i))] = 0;
  }
  for (final t in txs) {
    final day = DateTime(t.timestamp.year, t.timestamp.month, t.timestamp.day);
    if (bucketKey.containsKey(day)) {
      bucketKey[day] = (bucketKey[day] ?? 0) + t.amount;
    }
  }
  final entries = bucketKey.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  return [for (final e in entries) (day: e.key, total: e.value)];
}

/// Only successful transactions — used for totals on the dashboard.
List<PaymentTransaction> onlySuccessful(List<PaymentTransaction> txs) =>
    txs.where((t) => t.status == TransactionStatus.success).toList();

/// Count unique successful order ids for a rough "completed orders" stat
/// (admin cares about completed business volume, not gross raw rows).
int uniqueCompletedOrderCount(
    List<PurchaseOrder> orders, List<PaymentTransaction> txs) {
  final successOrderIds = {
    for (final t in onlySuccessful(txs)) t.orderId,
  };
  // If we have txs, prefer them; otherwise fall back to completed orders.
  if (successOrderIds.isNotEmpty) return successOrderIds.length;
  return orders.where((o) => o.status == OrderStatus.completed).length;
}
