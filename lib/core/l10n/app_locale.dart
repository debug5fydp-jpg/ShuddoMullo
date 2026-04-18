import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide language selection. The enum value is also mirrored into a
/// mutable static [AppLocale.current] so non-reactive consumers (most
/// importantly the `S` string class, which exposes plain getters rather
/// than Riverpod-hooked lookups) can read the current locale without a
/// ref.
enum AppLocale {
  bn(Locale('bn', 'BD')),
  en(Locale('en', 'US'));

  const AppLocale(this.flutterLocale);
  final Locale flutterLocale;

  /// Compact code used as the SharedPreferences value + for quick checks
  /// in string getters.
  String get code => name; // 'bn' | 'en'

  /// Non-reactive snapshot of the active locale. Kept in sync by
  /// [AppLocaleNotifier]. Read this from `S` getters so they don't need
  /// a BuildContext / Ref.
  static AppLocale current = AppLocale.bn;

  /// Local name shown in the language picker — always rendered in its
  /// own script so the user recognises it regardless of the UI's current
  /// language.
  String get nativeName => switch (this) {
        AppLocale.bn => 'বাংলা',
        AppLocale.en => 'English',
      };

  static AppLocale fromCode(String? code) {
    return AppLocale.values.firstWhere(
      (l) => l.code == code,
      orElse: () => AppLocale.bn,
    );
  }
}

const _kLocaleKey = 'app.locale';

/// Reads/writes the user's language choice through SharedPreferences and
/// mirrors the value into [AppLocale.current] on every change.
class AppLocaleNotifier extends StateNotifier<AppLocale> {
  AppLocaleNotifier() : super(AppLocale.current) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_kLocaleKey);
    final next = AppLocale.fromCode(stored);
    AppLocale.current = next;
    if (mounted) state = next;
  }

  Future<void> setLocale(AppLocale locale) async {
    AppLocale.current = locale;
    state = locale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocaleKey, locale.code);
  }
}

final appLocaleProvider =
    StateNotifierProvider<AppLocaleNotifier, AppLocale>((ref) {
  return AppLocaleNotifier();
});

/// Top-level locale-aware translator. Prefer this for one-off inline
/// strings that don't belong in the centralised `S` class (e.g.
/// screen-specific copy, validator messages, snackbar content). When
/// English is active it returns [en]; otherwise [bn].
String tr(String bn, String en) =>
    AppLocale.current == AppLocale.en ? en : bn;
