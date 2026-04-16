import 'package:cloud_firestore/cloud_firestore.dart';

/// Snapshot of a fair-price computation. Persisted so the thesis supervisor
/// can audit the exact inputs that produced each price recommendation.
class PriceCalculation {
  const PriceCalculation({
    required this.id,
    required this.cropId,
    required this.farmerId,
    required this.totalCost,
    required this.totalYieldKg,
    required this.costPerKg,
    required this.profitMargin,
    required this.fairPriceLow,
    required this.fairPriceHigh,
    required this.marketPrice,
    required this.createdAt,
  });

  final String id;
  final String cropId;
  final String farmerId;
  final double totalCost;
  final double totalYieldKg;
  final double costPerKg;
  final double profitMargin;
  final double fairPriceLow;
  final double fairPriceHigh;
  final double marketPrice;
  final DateTime createdAt;

  factory PriceCalculation.fromMap(String id, Map<String, dynamic> m) {
    return PriceCalculation(
      id: id,
      cropId: m['cropId'] as String? ?? '',
      farmerId: m['farmerId'] as String? ?? '',
      totalCost: (m['totalCost'] as num?)?.toDouble() ?? 0,
      totalYieldKg: (m['totalYieldKg'] as num?)?.toDouble() ?? 0,
      costPerKg: (m['costPerKg'] as num?)?.toDouble() ?? 0,
      profitMargin: (m['profitMargin'] as num?)?.toDouble() ?? 0,
      fairPriceLow: (m['fairPriceLow'] as num?)?.toDouble() ?? 0,
      fairPriceHigh: (m['fairPriceHigh'] as num?)?.toDouble() ?? 0,
      marketPrice: (m['marketPrice'] as num?)?.toDouble() ?? 0,
      createdAt:
          (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'cropId': cropId,
        'farmerId': farmerId,
        'totalCost': totalCost,
        'totalYieldKg': totalYieldKg,
        'costPerKg': costPerKg,
        'profitMargin': profitMargin,
        'fairPriceLow': fairPriceLow,
        'fairPriceHigh': fairPriceHigh,
        'marketPrice': marketPrice,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}
