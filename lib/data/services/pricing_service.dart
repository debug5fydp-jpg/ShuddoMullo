/// Centralised platform-margin / pricing helpers.
///
/// ShuddhoMullo sits between farmer and buyer: the farmer enters the
/// price they want to **earn**, the platform tacks on a small margin,
/// and the buyer pays the marked-up rate. After the order completes
/// the admin pays the farmer their expected price and keeps the
/// margin as platform profit.
///
///     farmer wants:        100 Tk/kg
///     platform margin:     10%   (configurable per-listing)
///     buyer sees / pays:   110 Tk/kg
///
/// All math is funneled through here so future tweaks (sliding scale,
/// minimum cap, currency rounding) live in one place.
class PricingService {
  PricingService._();

  /// Default markup a brand-new listing carries when no per-crop
  /// override has been set. Tweakable from the admin listing screen.
  static const double kDefaultPlatformMarginPercent = 3.0;

  /// Allowed range when admin or seed code sets a margin. Capped at
  /// 5% so a listing can never quietly tilt the trade against the
  /// farmer or the buyer beyond a small, expected service fee.
  static const double kMinMarginPercent = 0.0;
  static const double kMaxMarginPercent = 5.0;

  /// Returns the buyer-facing per-kg price computed from the farmer's
  /// expected per-kg price and a margin (in percent — i.e. 10.0 for
  /// 10%). Returns the exact value (no rounding to whole taka):
  /// rounding here distorts the effective margin badly at low prices
  /// — e.g. 3% on ৳19 lands at ৳19.57 truthfully, but the previous
  /// .roundToDouble() pushed it to ৳20, which made the platform fee
  /// read as ~5.3% instead of the configured 3%.
  ///
  /// Display code rounds at the format layer (Bn.taka uses .round())
  /// so end users still see whole taka where natural. The two-decimal
  /// shave below just keeps stored / arithmetic values free of binary
  /// FP noise (e.g. 19.5700000001).
  static double buyerPrice(double farmerPrice, double marginPercent) {
    if (farmerPrice <= 0) return 0;
    final clamped =
        marginPercent.clamp(kMinMarginPercent, kMaxMarginPercent);
    final raw = farmerPrice * (1 + clamped / 100);
    return (raw * 100).roundToDouble() / 100;
  }

  /// The platform's per-kg cut for a given farmer price + margin.
  /// Equivalent to `buyerPrice - farmerPrice` (same rounding rules).
  static double marginPerKg(double farmerPrice, double marginPercent) {
    return buyerPrice(farmerPrice, marginPercent) - farmerPrice;
  }
}
