import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cost_record.dart';
import '../models/crop.dart';
import '../models/price_calculation.dart';
import '../services/fair_price_service.dart';

/// CRUD for crops, cost records, and price-calculation snapshots.
///
/// When a farmer saves a cost record we immediately re-run the fair-price
/// engine and persist both the price-calc snapshot and the derived
/// costPerKg / fairPrice fields on the parent crop — that way the home
/// dashboard can read a single document per crop to render all stats.
class CropRepository {
  CropRepository(this._firestore, {FairPriceService? pricing})
      : _pricing = pricing ?? const FairPriceService();

  final FirebaseFirestore _firestore;
  final FairPriceService _pricing;

  CollectionReference<Map<String, dynamic>> get _crops =>
      _firestore.collection('crops');

  CollectionReference<Map<String, dynamic>> get _costs =>
      _firestore.collection('costs');

  CollectionReference<Map<String, dynamic>> get _priceCalcs =>
      _firestore.collection('priceCalculations');

  /// All crops listed by a single farmer — used by the farmer dashboard.
  Stream<List<Crop>> watchByFarmer(String farmerId) {
    return _crops
        .where('farmerId', isEqualTo: farmerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => Crop.fromMap(d.id, d.data())).toList());
  }

  /// Active (marketplace) listings — what buyers browse. Excludes drafts
  /// and already-sold crops. Paginated in the browse UI.
  Stream<List<Crop>> watchMarketplace({int limit = 20}) {
    return _crops
        .where('status', isEqualTo: 'active')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => Crop.fromMap(d.id, d.data())).toList());
  }

  Future<Crop?> fetch(String cropId) async {
    final doc = await _crops.doc(cropId).get();
    return doc.exists ? Crop.fromMap(doc.id, doc.data()!) : null;
  }

  Future<String> create(Crop crop) async {
    final doc = await _crops.add(crop.toMap());
    return doc.id;
  }

  Future<void> update(Crop crop) async {
    await _crops.doc(crop.id).set(crop.toMap(), SetOptions(merge: true));
  }

  Future<void> delete(String cropId) async {
    await _crops.doc(cropId).delete();
  }

  Future<void> markSold(String cropId) async {
    await _crops.doc(cropId).set(
      {'status': CropStatus.sold.name},
      SetOptions(merge: true),
    );
  }

  /// Admin-only: stamp today's market reference price onto a crop doc so
  /// the farmer's fair-price calc uses an authoritative number. Farmers
  /// no longer supply `marketPrice` on cost entry.
  Future<void> setMarketPrice(String cropId, double marketPrice) async {
    await _crops.doc(cropId).set(
      {'marketPrice': marketPrice},
      SetOptions(merge: true),
    );
  }

  /// Admin-only: dial the platform margin for a single listing. Buyer
  /// price + platform profit on every future order against this crop
  /// will use the new value; orders already written keep their stamped
  /// `farmerPricePerKg` unchanged so settlements stay locked.
  Future<void> setPlatformMargin(String cropId, double marginPercent) async {
    await _crops.doc(cropId).set(
      {'platformMarginPercent': marginPercent},
      SetOptions(merge: true),
    );
  }

  /// Save cost breakdown + recompute fair-price snapshot atomically. The
  /// derived fields (costPerKg, fairPriceLow/High) are written back to the
  /// crop doc so the dashboard doesn't need a second query.
  Future<PriceCalculation> addCostAndRecompute({
    required Crop crop,
    required double seed,
    required double fertilizer,
    required double labor,
    required double transport,
    required double other,
    // Optional now — defaults to whatever the admin has already stamped
    // onto the crop via setMarketPrice. Keeps the field on older tests
    // and any non-farmer caller that still wants to pass an explicit
    // override.
    double? marketPrice,
    double? profitMargin,
  }) async {
    final effectiveMarket = marketPrice ?? crop.marketPrice;
    final result = _pricing.compute(
      seed: seed,
      fertilizer: fertilizer,
      labor: labor,
      transport: transport,
      other: other,
      totalYieldKg: crop.expectedYieldKg,
      profitMargin: profitMargin,
    );

    final now = DateTime.now();

    final cost = CostRecord(
      id: '',
      cropId: crop.id,
      farmerId: crop.farmerId,
      seedCost: seed,
      fertilizerCost: fertilizer,
      laborCost: labor,
      transportCost: transport,
      otherCost: other,
      createdAt: now,
    );

    final priceCalc = PriceCalculation(
      id: '',
      cropId: crop.id,
      farmerId: crop.farmerId,
      totalCost: result.totalCost,
      totalYieldKg: crop.expectedYieldKg,
      costPerKg: result.costPerKg,
      profitMargin: result.profitMargin,
      fairPriceLow: result.fairPriceLow,
      fairPriceHigh: result.fairPriceHigh,
      marketPrice: effectiveMarket,
      createdAt: now,
    );

    final batch = _firestore.batch();
    batch.set(_costs.doc(), cost.toMap());
    final pcRef = _priceCalcs.doc();
    batch.set(pcRef, priceCalc.toMap());
    batch.set(
      _crops.doc(crop.id),
      {
        'costPerKg': result.costPerKg,
        'fairPriceLow': result.fairPriceLow,
        'fairPriceHigh': result.fairPriceHigh,
        'marketPrice': effectiveMarket,
      },
      SetOptions(merge: true),
    );
    await batch.commit();

    return PriceCalculation(
      id: pcRef.id,
      cropId: priceCalc.cropId,
      farmerId: priceCalc.farmerId,
      totalCost: priceCalc.totalCost,
      totalYieldKg: priceCalc.totalYieldKg,
      costPerKg: priceCalc.costPerKg,
      profitMargin: priceCalc.profitMargin,
      fairPriceLow: priceCalc.fairPriceLow,
      fairPriceHigh: priceCalc.fairPriceHigh,
      marketPrice: priceCalc.marketPrice,
      createdAt: priceCalc.createdAt,
    );
  }

  Stream<List<CostRecord>> watchCosts(String cropId) {
    return _costs
        .where('cropId', isEqualTo: cropId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => CostRecord.fromMap(d.id, d.data()))
            .toList());
  }

  /// Fair-price snapshots for a single crop ordered oldest → newest. The
  /// crop-history chart plots these chronologically so ascending order is
  /// the natural fit (index 0 is the earliest calculation).
  Stream<List<PriceCalculation>> watchPriceCalculations(String cropId) {
    return _priceCalcs
        .where('cropId', isEqualTo: cropId)
        .orderBy('createdAt')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => PriceCalculation.fromMap(d.id, d.data()))
            .toList());
  }
}
