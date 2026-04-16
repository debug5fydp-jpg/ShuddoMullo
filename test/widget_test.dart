// Smoke-test for the fair-price engine. Running the full app inside a
// widget test would require initialising Firebase with real credentials,
// which isn't appropriate for CI — instead this verifies the pure-Dart
// pricing logic that powers the whole thesis demo.

import 'package:flutter_test/flutter_test.dart';

import 'package:shuddhomullo/data/services/fair_price_service.dart';

void main() {
  group('FairPriceService', () {
    test('computes totalCost, costPerKg and fair price range', () {
      const service = FairPriceService(defaultProfitMargin: 0.20);
      final r = service.compute(
        seed: 5000,
        fertilizer: 8000,
        labor: 10000,
        transport: 2000,
        other: 1000,
        totalYieldKg: 1000,
      );
      // Total: 26000, cost/kg: 26, fair midpoint: 31.2, range [30, 33].
      expect(r.totalCost, 26000);
      expect(r.costPerKg, 26);
      expect(r.profitMargin, 0.20);
      expect(r.fairPriceLow, 30);
      expect(r.fairPriceHigh, 33);
    });

    test('previewProfitAt returns per-kg and total', () {
      const service = FairPriceService();
      final p = service.previewProfitAt(
        sellPricePerKg: 28,
        costPerKg: 24,
        totalYieldKg: 3000,
      );
      expect(p.profitPerKg, 4);
      expect(p.totalProfit, 12000);
    });

    test('previewProfitAt clamps negative totals to zero', () {
      const service = FairPriceService();
      final p = service.previewProfitAt(
        sellPricePerKg: 20,
        costPerKg: 25,
        totalYieldKg: 1000,
      );
      expect(p.profitPerKg, -5);
      expect(p.totalProfit, 0);
    });
  });
}
