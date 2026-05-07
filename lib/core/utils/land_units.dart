import '../l10n/app_locale.dart';

enum LandUnit { shotok, katha, bigha }

extension LandUnitX on LandUnit {
  String get label => switch (this) {
    LandUnit.shotok => tr('শতক', 'Decimal'),
    LandUnit.katha => tr('কাঠা', 'Katha'),
    LandUnit.bigha => tr('বিঘা', 'Bigha'),
  };

  double get shotokPerUnit => switch (this) {
    LandUnit.shotok => 1,
    LandUnit.katha => 1.65,
    LandUnit.bigha => 33,
  };

  double toAcres(double value) => (value * shotokPerUnit) / 100;

  double fromAcres(double acres) => (acres * 100) / shotokPerUnit;
}
