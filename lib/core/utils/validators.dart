import '../l10n/app_locale.dart';
import 'bn_numerals.dart';

/// Simple form validators. Kept tiny on purpose — thesis demo, not production.
class V {
  V._();

  static String? required(String? v, [String? msg]) =>
      (v == null || v.trim().isEmpty)
          ? (msg ?? tr('আবশ্যক', 'Required'))
          : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) {
      return tr('ইমেইল দিন', 'Enter email');
    }
    final re = RegExp(r'^[\w.\-+]+@[\w\-]+\.[\w\-.]+$');
    return re.hasMatch(v.trim())
        ? null
        : tr('সঠিক ইমেইল দিন', 'Enter a valid email');
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) {
      return tr('পাসওয়ার্ড দিন', 'Enter password');
    }
    return v.length < 6
        ? tr('অন্তত ৬ অক্ষরের পাসওয়ার্ড', 'Password must be at least 6 characters')
        : null;
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) {
      return tr('ফোন নম্বর দিন', 'Enter phone number');
    }
    // Accept either Latin or Bangla numerals — strip everything that
    // isn't a digit in either script, then count length.
    final digits = Bn.toLatin(v).replaceAll(RegExp(r'\D'), '');
    return digits.length >= 10
        ? null
        : tr('সঠিক ফোন নম্বর দিন', 'Enter a valid phone number');
  }

  static String? positiveNum(String? v) {
    if (v == null || v.trim().isEmpty) return tr('মান দিন', 'Enter a value');
    final n = Bn.parseDouble(v);
    if (n == null) return tr('সংখ্যা দিন', 'Enter a number');
    if (n <= 0) {
      return tr('শূন্যের বেশি মান দিন', 'Enter a value greater than zero');
    }
    return null;
  }

  /// Allows empty (treated as 0) and any value >= 0. Suitable for
  /// optional cost inputs where "0" is a legitimate answer (e.g. own
  /// seed stock → no seed cost).
  static String? nonNegativeNum(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = Bn.parseDouble(v);
    if (n == null) return tr('সংখ্যা দিন', 'Enter a number');
    if (n < 0) return tr('ঋণাত্মক মান নয়', 'Value cannot be negative');
    return null;
  }
}
