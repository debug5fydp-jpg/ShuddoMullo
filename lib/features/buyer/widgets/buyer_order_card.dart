import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/order.dart';

/// Buyer-side compact order tile used on the dashboard "active orders"
/// list. Shows crop, quantity, farmer→buyer route, status chip.
class BuyerOrderCard extends StatelessWidget {
  const BuyerOrderCard({super.key, required this.order});
  final PurchaseOrder order;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/buyer/order/${order.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CropIconChip(cropName: order.cropName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.cropName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        Bn.kg(order.quantityKg),
                        style: const TextStyle(
                            color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                StatusChip(status: order.status),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.person_outline,
                    size: 18, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  '${order.farmerName} - ${order.farmerLocation}',
                  style:
                      const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.arrow_forward,
                    size: 18, color: AppColors.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${order.buyerName} - ${order.buyerLocation}',
                    style:
                        const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            if (order.pickupAt != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.access_time,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    '${tr('পিক-আপ', 'Pickup')}: ${tr('আজ', 'today')} ${_hhmm(order.pickupAt!)}',
                    style: const TextStyle(
                        color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _hhmm(DateTime d) {
    final h = d.hour == 0 ? 12 : (d.hour > 12 ? d.hour - 12 : d.hour);
    final m = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $ampm';
  }
}
