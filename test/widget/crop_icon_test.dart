// Verifies that [CropIconChip] chooses the mockup-keyed icon + colours for
// each crop family (rice, potato, tomato, chilli) and honours [size]. Pure
// widget — no Firebase.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shuddhomullo/core/theme/app_colors.dart';
import 'package:shuddhomullo/core/widgets/crop_icon.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('CropIconChip', () {
    testWidgets('rice/paddy/ধান -> grass icon in accent green', (tester) async {
      await tester.pumpWidget(_host(const CropIconChip(cropName: 'ধান')));
      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, Icons.grass);
      expect(icon.color, AppColors.accentLight);
    });

    testWidgets('potato/আলু -> eco icon in orange', (tester) async {
      await tester.pumpWidget(_host(const CropIconChip(cropName: 'potato')));
      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, Icons.eco);
      expect(icon.color, AppColors.statOrange);
    });

    testWidgets('tomato -> fire icon in error red', (tester) async {
      await tester.pumpWidget(_host(const CropIconChip(cropName: 'tomato')));
      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, Icons.local_fire_department);
      expect(icon.color, AppColors.error);
    });

    testWidgets('chilli/কাঁচা -> fire icon in warning yellow', (tester) async {
      await tester.pumpWidget(_host(const CropIconChip(cropName: 'chilli')));
      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, Icons.local_fire_department);
      expect(icon.color, AppColors.warning);
    });

    testWidgets('unknown crop falls back to eco + accent', (tester) async {
      await tester
          .pumpWidget(_host(const CropIconChip(cropName: 'quinoa')));
      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, Icons.eco);
      expect(icon.color, AppColors.accentLight);
    });

    testWidgets('honours size on the outer Container', (tester) async {
      await tester.pumpWidget(
          _host(const CropIconChip(cropName: 'ধান', size: 64)));
      final container = tester.widget<Container>(find.byType(Container));
      expect(container.constraints?.maxWidth, 64);
      expect(container.constraints?.maxHeight, 64);
    });
  });
}
