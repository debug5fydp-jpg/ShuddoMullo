// Date/time formatters used on order cards + profile screens.

import 'package:flutter_test/flutter_test.dart';

import 'package:shuddhomullo/core/utils/formatters.dart';

void main() {
  group('timeAgoBn', () {
    test('under a minute -> এইমাত্র', () {
      final now = DateTime.now().subtract(const Duration(seconds: 10));
      expect(timeAgoBn(now), 'এইমাত্র');
    });

    test('minutes bucket', () {
      final t = DateTime.now().subtract(const Duration(minutes: 5));
      expect(timeAgoBn(t), '৫ মিনিট আগে');
    });

    test('hours bucket', () {
      final t = DateTime.now().subtract(const Duration(hours: 2));
      expect(timeAgoBn(t), '২ ঘণ্টা আগে');
    });

    test('days bucket', () {
      final t = DateTime.now().subtract(const Duration(days: 5));
      expect(timeAgoBn(t), '৫ দিন আগে');
    });

    test('months bucket', () {
      final t = DateTime.now().subtract(const Duration(days: 90));
      expect(timeAgoBn(t), '৩ মাস আগে');
    });
  });

  group('formatDateBn', () {
    test('renders day, Bangla month, and year', () {
      expect(formatDateBn(DateTime(2026, 1, 5)), '৫ জানুয়ারি, ২০২৬');
      expect(formatDateBn(DateTime(2025, 12, 31)), '৩১ ডিসেম্বর, ২০২৫');
    });
  });

  group('formatTime12', () {
    test('midnight is 12 AM', () {
      expect(formatTime12(DateTime(2026, 1, 1, 0, 0)), '12:00 AM');
    });

    test('noon is 12 PM', () {
      expect(formatTime12(DateTime(2026, 1, 1, 12, 0)), '12:00 PM');
    });

    test('afternoon drops 12 and marks PM', () {
      expect(formatTime12(DateTime(2026, 1, 1, 13, 30)), '1:30 PM');
    });

    test('pads minutes to two digits', () {
      expect(formatTime12(DateTime(2026, 1, 1, 9, 5)), '9:05 AM');
    });
  });
}
