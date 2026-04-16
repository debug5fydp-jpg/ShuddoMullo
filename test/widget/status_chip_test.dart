// Verifies that [StatusChip] renders the mockup-mandated label + background
// colour for each [OrderStatus] value. Pure widget — no Firebase.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shuddhomullo/core/constants/app_strings.dart';
import 'package:shuddhomullo/core/theme/app_colors.dart';
import 'package:shuddhomullo/core/widgets/status_chip.dart';
import 'package:shuddhomullo/data/models/order.dart' show OrderStatus;

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

Color _bgColorOf(WidgetTester tester) {
  final container = tester.widget<Container>(find.byType(Container));
  final deco = container.decoration as BoxDecoration;
  return deco.color!;
}

void main() {
  group('StatusChip', () {
    testWidgets('renders pending label with pending background', (tester) async {
      await tester.pumpWidget(_host(const StatusChip(status: OrderStatus.pending)));
      expect(find.text(S.orderStatusPending), findsOneWidget);
      expect(_bgColorOf(tester), AppColors.statusPendingBg);
    });

    testWidgets('renders discussion label with discussion background',
        (tester) async {
      await tester
          .pumpWidget(_host(const StatusChip(status: OrderStatus.discussion)));
      expect(find.text(S.orderStatusDiscussion), findsOneWidget);
      expect(_bgColorOf(tester), AppColors.statusDiscussionBg);
    });

    testWidgets('renders accepted label with accent background',
        (tester) async {
      await tester
          .pumpWidget(_host(const StatusChip(status: OrderStatus.accepted)));
      expect(find.text(S.orderStatusAccepted), findsOneWidget);
      expect(_bgColorOf(tester), AppColors.accentBg);
    });

    testWidgets('renders pickup label with pickup background', (tester) async {
      await tester
          .pumpWidget(_host(const StatusChip(status: OrderStatus.pickup)));
      expect(find.text(S.orderStatusPickup), findsOneWidget);
      expect(_bgColorOf(tester), AppColors.statusPickupBg);
    });

    testWidgets('renders transport label with transport background',
        (tester) async {
      await tester
          .pumpWidget(_host(const StatusChip(status: OrderStatus.transport)));
      expect(find.text(S.orderStatusTransport), findsOneWidget);
      expect(_bgColorOf(tester), AppColors.statusTransportBg);
    });

    testWidgets('renders completed + rejected with the expected backgrounds',
        (tester) async {
      await tester
          .pumpWidget(_host(const StatusChip(status: OrderStatus.completed)));
      expect(find.text(S.orderStatusCompleted), findsOneWidget);
      expect(_bgColorOf(tester), AppColors.statusCompletedBg);

      await tester
          .pumpWidget(_host(const StatusChip(status: OrderStatus.rejected)));
      expect(find.text(S.orderStatusRejected), findsOneWidget);
      expect(_bgColorOf(tester), AppColors.statusRejectedBg);
    });
  });
}
