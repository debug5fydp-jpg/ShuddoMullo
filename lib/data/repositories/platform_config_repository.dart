import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/pricing_service.dart';

/// Admin-controlled platform settings — currently just the global
/// margin percent, but the doc is intentionally a key/value bag so
/// future toggles (notification batching, demo-mode flag, etc.) can
/// land here without a schema migration.
///
/// Stored at `/config/platform`:
///
///     {
///       "marginPercent": 3.0
///     }
///
/// New crops inherit `marginPercent` as their starting per-listing
/// margin. Saving a new value also fans out to every active crop so
/// existing listings reprice immediately. Per-listing overrides stay
/// available on the admin listing detail screen for fine-tuning.
class PlatformConfigRepository {
  PlatformConfigRepository(this._firestore);

  final FirebaseFirestore _firestore;

  static const _docPath = 'config/platform';

  DocumentReference<Map<String, dynamic>> get _doc =>
      _firestore.doc(_docPath);

  /// Streams the current global margin. Falls back to
  /// [PricingService.kDefaultPlatformMarginPercent] when the doc
  /// hasn't been initialised yet.
  Stream<double> watchPlatformMargin() {
    return _doc.snapshots().map((snap) {
      final data = snap.data();
      final raw = data?['marginPercent'];
      if (raw is num) return raw.toDouble();
      return PricingService.kDefaultPlatformMarginPercent;
    });
  }

  /// One-shot fetch of the current margin — used at crop-create
  /// time so the new listing snapshots the active platform-wide
  /// value into its own `platformMarginPercent` field.
  Future<double> fetchPlatformMargin() async {
    final snap = await _doc.get();
    final raw = snap.data()?['marginPercent'];
    if (raw is num) return raw.toDouble();
    return PricingService.kDefaultPlatformMarginPercent;
  }

  /// Persist a new global margin. Clamps to the
  /// [PricingService.kMin/kMaxMarginPercent] range, writes the
  /// config doc, then batch-updates every *active* crop so the
  /// change reaches buyers on the next snapshot. Sold + draft
  /// crops are left alone — sold ones because their orders already
  /// captured a frozen `farmerPricePerKg`, drafts because they
  /// haven't published yet and will pick up the new default at
  /// publish-time.
  Future<void> setPlatformMargin(double marginPercent) async {
    final clamped = marginPercent.clamp(
      PricingService.kMinMarginPercent,
      PricingService.kMaxMarginPercent,
    );
    await _doc.set(
      {'marginPercent': clamped},
      SetOptions(merge: true),
    );

    final activeCrops = await _firestore
        .collection('crops')
        .where('status', isEqualTo: 'active')
        .get();
    if (activeCrops.docs.isEmpty) return;

    // Firestore batch caps at 500 writes — chunk if a future demo
    // ever has more active listings than that.
    const chunkSize = 400;
    for (var i = 0; i < activeCrops.docs.length; i += chunkSize) {
      final batch = _firestore.batch();
      final slice = activeCrops.docs.skip(i).take(chunkSize);
      for (final doc in slice) {
        batch.set(
          doc.reference,
          {'platformMarginPercent': clamped},
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    }
  }
}
