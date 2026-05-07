import 'package:flutter_test/flutter_test.dart';
import 'package:shuddhomullo/core/utils/land_units.dart';

void main() {
  group('LandUnit conversions', () {
    test('shotok converts to acres', () {
      expect(LandUnit.shotok.toAcres(100), 1);
    });

    test('katha converts to acres using 1.65 shotok per katha', () {
      expect(LandUnit.katha.toAcres(20), closeTo(0.33, 0.0001));
    });

    test('bigha converts to acres using 33 shotok per bigha', () {
      expect(LandUnit.bigha.toAcres(3), closeTo(0.99, 0.0001));
    });

    test('fromAcres converts back to selected unit', () {
      expect(LandUnit.bigha.fromAcres(0.33), closeTo(1, 0.0001));
      expect(LandUnit.katha.fromAcres(0.33), closeTo(20, 0.0001));
      expect(LandUnit.shotok.fromAcres(0.33), closeTo(33, 0.0001));
    });
  });
}
