// Verifies that [StatCard] surfaces the title, value, and icon supplied by
// the caller. Pure widget — no Firebase, no providers needed.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shuddhomullo/core/theme/app_colors.dart';
import 'package:shuddhomullo/core/widgets/stat_card.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('StatCard', () {
    testWidgets('shows the passed value and label text', (tester) async {
      await tester.pumpWidget(_host(const StatCard(
        icon: Icons.local_shipping,
        value: '১২',
        label: 'আজকের অর্ডার',
        accent: AppColors.statOrange,
        background: AppColors.statOrangeBg,
      )));

      expect(find.text('১২'), findsOneWidget);
      expect(find.text('আজকের অর্ডার'), findsOneWidget);
    });

    testWidgets('renders the supplied icon', (tester) async {
      await tester.pumpWidget(_host(const StatCard(
        icon: Icons.assignment,
        value: '৫',
        label: 'অপেক্ষমাণ অর্ডার',
        accent: AppColors.statBlue,
        background: AppColors.statBlueBg,
      )));

      final icon = tester.widget<Icon>(find.byIcon(Icons.assignment));
      expect(icon.color, AppColors.statBlue);
    });

    testWidgets('paints the provided background colour on its Material',
        (tester) async {
      await tester.pumpWidget(_host(const StatCard(
        icon: Icons.attach_money,
        value: '৳১,২০০',
        label: 'আজকের আয়',
        accent: AppColors.statPurple,
        background: AppColors.statPurpleBg,
      )));

      final material = tester.widget<Material>(
        find.ancestor(of: find.byIcon(Icons.attach_money), matching: find.byType(Material)).first,
      );
      expect(material.color, AppColors.statPurpleBg);
    });

    testWidgets('invokes onTap when tapped', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_host(StatCard(
        icon: Icons.check,
        value: '৭',
        label: 'সম্পন্ন',
        accent: AppColors.statGreen,
        background: AppColors.statGreenBg,
        onTap: () => taps++,
      )));

      await tester.tap(find.byType(StatCard));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });
  });
}
