// Bangla-digit helper. These values are the single source of truth for how
// quantities/prices are rendered across the app, so regressions here would
// break every screen that uses [Bn].

import 'package:flutter_test/flutter_test.dart';

import 'package:shuddhomullo/core/utils/bn_numerals.dart';

void main() {
  group('Bn.d', () {
    test('converts Latin digits to Bangla digits', () {
      expect(Bn.d('0123456789'), '০১২৩৪৫৬৭৮৯');
    });

    test('leaves non-digit characters alone', () {
      expect(Bn.d('5 kg, 30%'), '৫ kg, ৩০%');
    });

    test('returns empty string for null', () {
      expect(Bn.d(null), '');
    });
  });

  group('Bn.taka', () {
    test('prefixes ৳ and rounds to integer', () {
      // .round() is bankers-style half-away-from-zero in Dart: 1234.5 -> 1235.
      expect(Bn.taka(1234.4), '৳১,২৩৪');
      expect(Bn.taka(1234.5), '৳১,২৩৫');
    });

    test('groups thousands for large amounts', () {
      expect(Bn.taka(1000000), '৳১,০০০,০০০');
    });

    test('omits symbol when withSymbol is false', () {
      expect(Bn.taka(120, withSymbol: false), '১২০');
    });
  });

  group('Bn.kg and Bn.acres', () {
    test('kg formats with grouping + suffix', () {
      expect(Bn.kg(1200), '১,২০০ কেজি');
    });

    test('acres preserves a single decimal place', () {
      expect(Bn.acres(1.5), '১.৫ একর');
    });
  });
}
