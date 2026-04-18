/// Simple form validators. Kept tiny on purpose — thesis demo, not production.
class V {
  V._();

  static String? required(String? v, [String msg = 'আবশ্যক']) =>
      (v == null || v.trim().isEmpty) ? msg : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'ইমেইল দিন';
    final re = RegExp(r'^[\w.\-+]+@[\w\-]+\.[\w\-.]+$');
    return re.hasMatch(v.trim()) ? null : 'সঠিক ইমেইল দিন';
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'পাসওয়ার্ড দিন';
    return v.length < 6 ? 'অন্তত ৬ অক্ষরের পাসওয়ার্ড' : null;
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'ফোন নম্বর দিন';
    final digits = v.replaceAll(RegExp(r'\D'), '');
    return digits.length >= 10 ? null : 'সঠিক ফোন নম্বর দিন';
  }

  static String? positiveNum(String? v) {
    if (v == null || v.trim().isEmpty) return 'মান দিন';
    final n = num.tryParse(v.trim());
    if (n == null) return 'সংখ্যা দিন';
    if (n <= 0) return 'শূন্যের বেশি মান দিন';
    return null;
  }

  /// Allows empty (treated as 0) and any value >= 0. Suitable for
  /// optional cost inputs where "0" is a legitimate answer (e.g. own
  /// seed stock → no seed cost).
  static String? nonNegativeNum(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = num.tryParse(v.trim());
    if (n == null) return 'সংখ্যা দিন';
    if (n < 0) return 'ঋণাত্মক মান নয়';
    return null;
  }
}
