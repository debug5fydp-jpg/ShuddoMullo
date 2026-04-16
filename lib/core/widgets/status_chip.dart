import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../constants/app_strings.dart';
import '../../data/models/order.dart' show OrderStatus;

/// Pill-shaped status chip shown on order cards. Colour + label derived from
/// [OrderStatus]. Pending=yellow, discussion=orange, pickup=orange,
/// transport=blue, completed=green, rejected=red.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (status) {
      OrderStatus.pending => (
          AppColors.statusPendingBg,
          AppColors.statusDiscussion,
          S.orderStatusPending,
        ),
      OrderStatus.discussion => (
          AppColors.statusDiscussionBg,
          AppColors.statusDiscussion,
          S.orderStatusDiscussion,
        ),
      OrderStatus.accepted => (
          AppColors.accentBg,
          AppColors.accentLight,
          S.orderStatusAccepted,
        ),
      OrderStatus.pickup => (
          AppColors.statusPickupBg,
          AppColors.statusPickup,
          S.orderStatusPickup,
        ),
      OrderStatus.transport => (
          AppColors.statusTransportBg,
          AppColors.statusTransport,
          S.orderStatusTransport,
        ),
      OrderStatus.completed => (
          AppColors.statusCompletedBg,
          AppColors.statusCompleted,
          S.orderStatusCompleted,
        ),
      OrderStatus.rejected => (
          AppColors.statusRejectedBg,
          AppColors.statusRejected,
          S.orderStatusRejected,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
