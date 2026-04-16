// Form validator suite. [V] is used by every auth + onboarding form; any
// drift here shows up as user-facing text, so we pin the exact messages.

import 'package:flutter_test/flutter_test.dart';

import 'package:shuddhomullo/core/utils/validators.dart';

void main() {
  group('V.required', () {
    test('rejects null and empty / whitespace-only values', () {
      expect(V.required(null), 'আবশ্যক');
      expect(V.required(''), 'আবশ্যক');
      expect(V.required('   '), 'আবশ্যক');
    });

    test('accepts non-empty values', () {
      expect(V.required('ok'), isNull);
    });

    test('respects a custom message', () {
      expect(V.required(null, 'নাম দিন'), 'নাম দিন');
    });
  });

  group('V.email', () {
    test('rejects empty and malformed addresses', () {
      expect(V.email(''), 'ইমেইল দিন');
      expect(V.email('not-an-email'), 'সঠিক ইমেইল দিন');
      expect(V.email('a@b'), 'সঠিক ইমেইল দিন');
    });

    test('accepts well-formed addresses', () {
      expect(V.email('user@example.com'), isNull);
      expect(V.email('a.b+c@foo-bar.co'), isNull);
    });
  });

  group('V.password', () {
    test('rejects empty passwords', () {
      expect(V.password(''), 'পাসওয়ার্ড দিন');
    });

    test('rejects short passwords', () {
      expect(V.password('12345'), 'অন্তত ৬ অক্ষরের পাসওয়ার্ড');
    });

    test('accepts passwords with 6+ chars', () {
      expect(V.password('123456'), isNull);
    });
  });

  group('V.phone', () {
    test('rejects too-short digit strings', () {
      expect(V.phone('123'), 'সঠিক ফোন নম্বর দিন');
    });

    test('accepts 10+ digit numbers and strips non-digit chars', () {
      expect(V.phone('01712345678'), isNull);
      expect(V.phone('+880 171-234-5678'), isNull);
    });
  });

  group('V.positiveNum', () {
    test('rejects empty / non-numeric input', () {
      expect(V.positiveNum(''), 'মান দিন');
      expect(V.positiveNum('abc'), 'সংখ্যা দিন');
    });

    test('rejects zero and negatives', () {
      expect(V.positiveNum('0'), 'শূন্যের বেশি মান দিন');
      expect(V.positiveNum('-5'), 'শূন্যের বেশি মান দিন');
    });

    test('accepts positive numbers incl. decimals', () {
      expect(V.positiveNum('1'), isNull);
      expect(V.positiveNum('1.5'), isNull);
    });
  });
}
