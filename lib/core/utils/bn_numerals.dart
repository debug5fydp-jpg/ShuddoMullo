/// Converts Latin digits (0–9) in a string to Bangla digits (০–৯).
/// The UI mockups show every quantity, amount, and date rendered in Bangla
/// digits — this helper is the single source of truth for that conversion.
class Bn {
  Bn._();

  static const _map = {
    '0': '০',
    '1': '১',
    '2': '২',
    '3': '৩',
    '4': '৪',
    '5': '৫',
    '6': '৬',
    '7': '৭',
    '8': '৮',
    '9': '৯',
  };

  static const _reverse = {
    '০': '0',
    '১': '1',
    '২': '2',
    '৩': '3',
    '৪': '4',
    '৫': '5',
    '৬': '6',
    '৭': '7',
    '৮': '8',
    '৯': '9',
  };

  /// Translate all Latin digits in [input] to Bangla digits.
  static String d(Object? input) {
    if (input == null) return '';
    final s = input.toString();
    final buf = StringBuffer();
    for (final ch in s.split('')) {
      buf.write(_map[ch] ?? ch);
    }
    return buf.toString();
  }

  /// Translate all Bangla digits in [input] to Latin digits. Used when
  /// parsing user input so `double.parse` / `num.tryParse` accept it
  /// regardless of which script the user typed.
  static String toLatin(String? input) {
    if (input == null) return '';
    final buf = StringBuffer();
    for (final ch in input.split('')) {
      buf.write(_reverse[ch] ?? ch);
    }
    return buf.toString();
  }

  /// Locale-agnostic numeric parsing. Trims, normalises any Bangla
  /// digits to Latin, and delegates to `double.tryParse`. Returns null
  /// for empty or unparseable input.
  static double? parseDouble(String? input) {
    if (input == null) return null;
    final s = toLatin(input).trim();
    if (s.isEmpty) return null;
    return double.tryParse(s);
  }

  /// Format a taka amount with grouping (1,000 -> ১,০০০) and the ৳ prefix.
  static String taka(num amount, {bool withSymbol = true}) {
    final rounded = amount.round();
    final grouped = _groupThousands(rounded.toString());
    return '${withSymbol ? '৳' : ''}${d(grouped)}';
  }

  /// Format a price-per-kg string: "২৪ টাকা/কেজি".
  static String perKg(num amount) => '${d(amount.toStringAsFixed(0))} টাকা/কেজি';

  /// Format a fair-price range like "২৭–৩০ টাকা/কেজি".
  static String priceRange(num low, num high) =>
      '${d(low.toStringAsFixed(0))}–${d(high.toStringAsFixed(0))} টাকা/কেজি';

  /// Format kilograms: "১,২০০ কেজি".
  static String kg(num kilos) => '${d(_groupThousands(kilos.round().toString()))} কেজি';

  /// "১.৫ একর" (acres) — preserves decimal.
  static String acres(num v) => '${d(v.toStringAsFixed(1))} একর';

  static String _groupThousands(String digits) {
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final fromRight = digits.length - i;
      if (i > 0 && fromRight > 0 && fromRight % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return buf.toString();
  }
}
