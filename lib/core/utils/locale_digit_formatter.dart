import 'package:flutter/services.dart';

import '../l10n/app_locale.dart';
import 'bn_numerals.dart';

/// Mirrors digits typed into a numeric `TextField` into the active
/// locale's script:
///
///   • In Bangla mode every Latin digit becomes its Bangla equivalent
///     (so typing `5` shows up as `৫`).
///   • In English mode every Bangla digit becomes its Latin equivalent
///     (typing on a Bangla keyboard still ends up as `0–9`).
///
/// Non-digit characters that pass through (a decimal `.`, a backspace,
/// the `-` sign) are left alone so the user can still type fractional
/// or negative values when the parent field allows them.
///
/// This is paired with `Bn.parseDouble(...)` on the read-side of every
/// form so submission logic doesn't have to care which script was used.
class LocaleDigitFormatter extends TextInputFormatter {
  const LocaleDigitFormatter();

  /// Convenience list — drop this in a `TextFormField`'s
  /// `inputFormatters:` to get locale-aware digits with no fuss:
  ///
  /// ```dart
  /// TextFormField(
  ///   inputFormatters: LocaleDigitFormatter.list,
  ///   keyboardType: TextInputType.numberWithOptions(decimal: true),
  ///   ...
  /// )
  /// ```
  static const List<TextInputFormatter> list = [LocaleDigitFormatter()];

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    final isBn = AppLocale.current == AppLocale.bn;
    final buf = StringBuffer();
    for (final ch in text.split('')) {
      buf.write(isBn ? _toBn(ch) : _toLatin(ch));
    }
    final converted = buf.toString();

    // Every conversion is 1-char → 1-char so the cursor / selection
    // can stay where it is in the new string.
    return TextEditingValue(
      text: converted,
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }

  String _toBn(String ch) {
    switch (ch) {
      case '0':
        return '০';
      case '1':
        return '১';
      case '2':
        return '২';
      case '3':
        return '৩';
      case '4':
        return '৪';
      case '5':
        return '৫';
      case '6':
        return '৬';
      case '7':
        return '৭';
      case '8':
        return '৮';
      case '9':
        return '৯';
      default:
        return ch;
    }
  }

  String _toLatin(String ch) => Bn.toLatin(ch);
}
