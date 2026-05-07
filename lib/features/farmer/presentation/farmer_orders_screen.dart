import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/order.dart';
import '../../../data/services/providers.dart';
import '../providers/farmer_providers.dart';

/// Farmer-side "আমার অর্ডার" list. Coloured left border per status, shows
/// buyer/middleman info and accept/reject actions while the order is
/// still pending or in discussion.
class FarmerOrdersScreen extends ConsumerWidget {
  const FarmerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(farmerOrdersProvider).valueOrNull ?? const [];
    return AppScaffold(
      title: S.myOrders,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OrganicButton(
            label: tr('নতুন অফার তৈরি করুন', 'Create new offer'),
            icon: Icons.add_circle_outline,
            size: OrganicButtonSize.large,
            fullWidth: true,
            onPressed: () => context.push('/farmer/add-crop'),
          ),
          const SizedBox(height: 16),
          if (orders.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 60),
              child: Center(
                child: Text(
                  tr('এখনও কোনো অর্ডার আসেনি', 'No orders yet'),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...orders.map(
              (o) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _OrderCard(order: o),
              ),
            ),
        ],
      ),
    );
  }
}

class _OrderCard extends ConsumerWidget {
  const _OrderCard({required this.order});
  final PurchaseOrder order;

  Color get _borderAccent => switch (order.status) {
    OrderStatus.pending => AppColors.statusPending,
    OrderStatus.discussion => AppColors.statusDiscussion,
    OrderStatus.accepted => AppColors.accentLight,
    OrderStatus.pickup => AppColors.statusPickup,
    OrderStatus.transport => AppColors.statusTransport,
    OrderStatus.completed => AppColors.statusCompleted,
    OrderStatus.rejected => AppColors.error,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 6,
              decoration: BoxDecoration(
                color: _borderAccent,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusChip(status: order.status),
                        const Spacer(),
                        Text(
                          timeAgoBn(order.createdAt),
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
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
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                '${Bn.kg(order.quantityKg)}  •  ${Bn.d(order.offeredPricePerKg.round())} ${tr('টাকা/কেজি', 'Tk/kg')}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Buyer info box — avatar + "ব্যবসায়ী/ক্রেতা <name>"
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const CircleAvatar(
                                radius: 16,
                                backgroundColor: AppColors.accentBg,
                                child: Icon(
                                  Icons.person,
                                  color: AppColors.accent,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr(
                                        'ব্যবসায়ী ${order.buyerName}',
                                        'Trader ${order.buyerName}',
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (order.buyerPhone.isNotEmpty)
                                      Text(
                                        tr(
                                          'মোবাইল: ${Bn.d(order.buyerPhone)}',
                                          'Mobile: ${order.buyerPhone}',
                                        ),
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    Text(
                                      tr(
                                        'প্রস্তাবিত মূল্য: ${Bn.d(order.offeredPricePerKg.round())} টাকা/কেজি',
                                        'Offered price: ${Bn.d(order.offeredPricePerKg.round())} Tk/kg',
                                      ),
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (order.buyerPhone.isNotEmpty)
                                _CallButton(phone: order.buyerPhone),
                            ],
                          ),
                          if (order.paid) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text(
                                  tr('পেমেন্ট স্ট্যাটাস: ', 'Payment status: '),
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  tr('প্রাপ্ত ✓', 'Received ✓'),
                                  style: const TextStyle(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Total price summary — light green surface
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.accentBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              tr('মোট মূল্য:', 'Total price:'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            Bn.taka(order.totalAmount),
                            style: const TextStyle(
                              color: AppColors.accentLight,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildActions(context, ref),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context, WidgetRef ref) {
    Future<void> updateStatus(OrderStatus s) async {
      await ref.read(orderRepositoryProvider).updateStatus(order, s);
    }

    switch (order.status) {
      case OrderStatus.pending:
      case OrderStatus.discussion:
        return Row(
          children: [
            Expanded(
              child: OrganicButton(
                label: S.reject,
                icon: Icons.close,
                variant: OrganicButtonVariant.destructive,
                fullWidth: true,
                onPressed: () => updateStatus(OrderStatus.rejected),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OrganicButton(
                label: S.accept,
                icon: Icons.check,
                fullWidth: true,
                onPressed: () => updateStatus(OrderStatus.accepted),
              ),
            ),
          ],
        );
      case OrderStatus.accepted:
        // Farmer has accepted the order; next step is loading the goods.
        return OrganicButton(
          label: tr('লোড করা হয়েছে', 'Loaded'),
          icon: Icons.inventory_2_outlined,
          size: OrganicButtonSize.large,
          fullWidth: true,
          onPressed: () => updateStatus(OrderStatus.pickup),
        );
      case OrderStatus.pickup:
        // Farmer loaded; start the delivery trip.
        return OrganicButton(
          label: tr('ট্রিপ শুরু করুন', 'Start trip'),
          icon: Icons.local_shipping_outlined,
          size: OrganicButtonSize.large,
          fullWidth: true,
          onPressed: () => updateStatus(OrderStatus.transport),
        );
      case OrderStatus.transport:
        // Farmer is done handing off; completion is now the buyer's
        // confirmation. Show a waiting hint instead of a progress button.
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.statusTransportBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.hourglass_bottom,
                color: AppColors.statusTransport,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr(
                    'ব্যবসায়ীর প্রাপ্তি নিশ্চিতকরণের অপেক্ষায়',
                    'Waiting for buyer to confirm receipt',
                  ),
                  style: const TextStyle(
                    color: AppColors.statusTransport,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      case OrderStatus.completed:
        return OrganicButton(
          label: S.viewDetails,
          variant: OrganicButtonVariant.ghost,
          fullWidth: true,
          onPressed: () => context.push('/farmer/order/${order.id}'),
        );
      case OrderStatus.rejected:
        return const SizedBox.shrink();
    }
  }
}

/// Square call button shown alongside action buttons or inside info panels.
/// Tapping opens the system dialer with the given number pre-filled.
class _CallButton extends StatelessWidget {
  const _CallButton({required this.phone});
  final String phone;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accentBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => launchDial(context, phone),
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(Icons.phone, color: AppColors.accent),
        ),
      ),
    );
  }
}
