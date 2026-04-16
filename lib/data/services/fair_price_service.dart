import 'dart:math' as math;

/// Result of a fair-price computation. The fair price is expressed as a
/// narrow range (low → high) because agricultural prices are typically
/// quoted that way in the bazaar (e.g. ২৭–৩০ টাকা/কেজি in the mockups).
class FairPriceResult {
  const FairPriceResult({
    required this.totalCost,
    required this.costPerKg,
    required this.fairPriceLow,
    required this.fairPriceHigh,
    required this.profitMargin,
  });

  final double totalCost;
  final double costPerKg;
  final double fairPriceLow;
  final double fairPriceHigh;
  final double profitMargin;
}

/// Core pricing engine — the algorithmic heart of the thesis.
///
///   totalCost   = seed + fertilizer + labor + transport + other
///   costPerKg   = totalCost / totalYieldKg
///   fairPrice   = costPerKg × (1 + profitMargin)
///
/// A ±5% band around fair price is returned so the farmer sees a realistic
/// negotiation range rather than a single rigid number. Default profit
/// margin is 20% per the thesis spec.
class FairPriceService {
  const FairPriceService({this.defaultProfitMargin = 0.20});

  final double defaultProfitMargin;

  FairPriceResult compute({
    required double seed,
    required double fertilizer,
    required double labor,
    required double transport,
    required double other,
    required double totalYieldKg,
    double? profitMargin,
  }) {
    final margin = profitMargin ?? defaultProfitMargin;
    final total = seed + fertilizer + labor + transport + other;

    // Guard against divide-by-zero for draft crops without a yield estimate.
    final yield = totalYieldKg <= 0 ? 1 : totalYieldKg;
    final costPerKg = total / yield;

    final fair = costPerKg * (1 + margin);

    // ±5% band around the computed fair price, rounded to whole taka.
    final low = (fair * 0.95).roundToDouble();
    final high = (fair * 1.05).roundToDouble();

    return FairPriceResult(
      totalCost: total,
      costPerKg: costPerKg,
      fairPriceLow: low,
      fairPriceHigh: high,
      profitMargin: margin,
    );
  }

  /// Quick profit preview shown on the price-info screen when the farmer
  /// considers selling at a specific market price (e.g. "যদি আপনি ২৮
  /// টাকা/কেজি দরে বিক্রয় করেন…").
  ({double profitPerKg, double totalProfit}) previewProfitAt({
    required double sellPricePerKg,
    required double costPerKg,
    required double totalYieldKg,
  }) {
    final perKg = sellPricePerKg - costPerKg;
    final total = perKg * totalYieldKg;
    return (profitPerKg: perKg, totalProfit: math.max(total, 0));
  }
}
