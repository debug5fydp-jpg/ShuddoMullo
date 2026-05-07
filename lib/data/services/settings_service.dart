import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences keys for the per-user notification toggles shown on the
/// farmer and buyer profile screens. Centralised here so screens can never
/// typo a key and silently read the wrong slot.
const String kDailyAlert = 'farmer.daily_alert';
const String kOfferAlert = 'farmer.offer_alert';
const String kNewOrder = 'buyer.new_order';
const String kPaymentAlert = 'buyer.payment_alert';
const String kPickupReminder = 'buyer.pickup_reminder';

String kPriceAlertsFor(String uid) => 'farmer.price_alerts_v1::$uid';

/// Thin wrapper around [SharedPreferences] for lightweight user-facing
/// settings (notification toggles etc.). All methods are synchronous after
/// the service is resolved via [settingsServiceProvider], since the
/// underlying prefs instance caches values in memory.
class SettingsService {
  SettingsService(this._prefs);

  final SharedPreferences _prefs;

  bool getBool(String key, {bool defaultValue = true}) {
    return _prefs.getBool(key) ?? defaultValue;
  }

  Future<void> setBool(String key, bool value) async {
    await _prefs.setBool(key, value);
  }

  List<String> getStringList(String key) {
    return _prefs.getStringList(key) ?? const <String>[];
  }

  Future<void> setStringList(String key, List<String> value) async {
    await _prefs.setStringList(key, value);
  }
}

/// Opens [SharedPreferences] once and exposes the [SettingsService]. Screens
/// should `ref.watch(settingsServiceProvider)` and branch on the AsyncValue
/// so they can render with defaults while prefs are still loading.
final settingsServiceProvider = FutureProvider<SettingsService>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return SettingsService(prefs);
});
