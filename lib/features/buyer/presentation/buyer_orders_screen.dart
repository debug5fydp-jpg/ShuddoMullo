import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/order.dart';
import '../../../data/services/providers.dart';
import '../providers/buyer_providers.dart';

/// Buyer order list with a search box, status filter pills, and a filter
/// button — mirrors the মধ্যস্থতাকারী "অর্ডার তালিকা" screen from the mockups.
class BuyerOrdersScreen extends ConsumerStatefulWidget {
  const BuyerOrdersScreen({super.key});

  @override
  ConsumerState<BuyerOrdersScreen> createState() => _BuyerOrdersScreenState();
}

class _BuyerOrdersScreenState extends ConsumerState<BuyerOrdersScreen> {
  final _search = TextEditingController();
  OrderStatus? _statusFilter;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(buyerOrdersProvider).valueOrNull ?? const [];
    final query = _search.text.trim().toLowerCase();

    final filtered = orders.where((o) {
      final matchesQuery = query.isEmpty ||
          o.cropName.toLowerCase().contains(query) ||
          o.farmerName.toLowerCase().contains(query) ||
          o.buyerName.toLowerCase().contains(query);
      final matchesStatus =
          _statusFilter == null || o.status == _statusFilter;
      return matchesQuery && matchesStatus;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.menu),
                  onPressed: () {},
                ),
                const Spacer(),
                const Column(
                  children: [
                    Text(S.appName,
                        style: TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w800,
                        )),
                    Text(S.roleBuyer,
                        style:
                            TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
                const Spacer(),
                const NotificationBell(),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              S.orderList,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: S.searchCrops,
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: S.all,
                    selected: _statusFilter == null,
                    onTap: () => setState(() => _statusFilter = null),
                  ),
                  _FilterChip(
                    label: S.orderStatusPending,
                    selected: _statusFilter == OrderStatus.pending,
                    onTap: () =>
                        setState(() => _statusFilter = OrderStatus.pending),
                  ),
                  _FilterChip(
                    label: S.orderStatusTransport,
                    selected: _statusFilter == OrderStatus.transport,
                    onTap: () => setState(
                        () => _statusFilter = OrderStatus.transport),
                  ),
                  _FilterChip(
                    label: S.orderStatusCompleted,
                    selected: _statusFilter == OrderStatus.completed,
                    onTap: () => setState(
                        () => _statusFilter = OrderStatus.completed),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.filter_alt_outlined),
              label: const Text(S.filter),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                  child: Text('কোনো অর্ডার পাওয়া যায়নি',
                      style: TextStyle(color: AppColors.textSecondary)),
                ),
              )
            else
              ...filtered.map((o) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _BuyerOrderListTile(order: o),
                  )),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.accent : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _BuyerOrderListTile extends ConsumerWidget {
  const _BuyerOrderListTile({required this.order});
  final PurchaseOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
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
                      '${Bn.kg(order.quantityKg)}  •  ৳${Bn.d(order.offeredPricePerKg.round())}/কেজি',
                      style:
                          const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              StatusChip(status: order.status),
            ],
          ),
          const SizedBox(height: 10),
          // Farmer → Buyer line (seller→buyer direction to match mockup)
          Row(
            children: [
              const Icon(Icons.person_outline,
                  size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  [order.farmerName, order.farmerLocation]
                      .where((s) => s.isNotEmpty)
                      .join(' - '),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.arrow_forward,
                  size: 16, color: AppColors.accent),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  [order.buyerName, order.buyerLocation]
                      .where((s) => s.isNotEmpty)
                      .join(' - '),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          if (_scheduleLabel(order) != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(_scheduleIcon(order),
                    size: 16, color: AppColors.textMuted),
                const SizedBox(width: 4),
                Text(
                  _scheduleLabel(order)!,
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          _buildActions(context, ref),
        ],
      ),
    );
  }

  String? _scheduleLabel(PurchaseOrder o) {
    switch (o.status) {
      case OrderStatus.pickup:
        final at = o.pickupAt;
        if (at == null) return null;
        return 'পিক-আপ: ${formatDateBn(at)} ${formatTime12(at)}';
      case OrderStatus.transport:
        final at = o.deliverAt;
        if (at == null) return null;
        return 'পৌঁছাবে: ${formatTime12(at)}';
      default:
        return null;
    }
  }

  IconData _scheduleIcon(PurchaseOrder o) {
    return o.status == OrderStatus.transport
        ? Icons.local_shipping_outlined
        : Icons.access_time;
  }

  Widget _buildActions(BuildContext context, WidgetRef ref) {
    Future<void> updateStatus(OrderStatus s) async {
      await ref.read(orderRepositoryProvider).updateStatus(order, s);
    }

    Widget callBtn() => _CallButton(phone: order.farmerPhone);

    switch (order.status) {
      case OrderStatus.pickup:
        return Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => updateStatus(OrderStatus.transport),
                icon: const Icon(Icons.check),
                label: const Text('পিক-আপ নিশ্চিত'),
              ),
            ),
            const SizedBox(width: 10),
            callBtn(),
          ],
        );
      case OrderStatus.transport:
        return Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => updateStatus(OrderStatus.completed),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('ডেলিভার নিশ্চিত'),
              ),
            ),
            const SizedBox(width: 10),
            callBtn(),
          ],
        );
      case OrderStatus.accepted:
        // Buyer has a signed-off offer but pickup hasn't started yet —
        // they can kick it off from here.
        return Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => updateStatus(OrderStatus.pickup),
                icon: const Icon(Icons.local_shipping_outlined),
                label: const Text('পিক-আপ শুরু'),
              ),
            ),
            const SizedBox(width: 10),
            callBtn(),
          ],
        );
      case OrderStatus.pending:
      case OrderStatus.discussion:
        // Waiting on the farmer — just offer a direct line so the buyer
        // can nudge them by phone.
        if (order.farmerPhone.isEmpty) return const SizedBox.shrink();
        return Align(
          alignment: Alignment.centerRight,
          child: _CallButton(phone: order.farmerPhone),
        );
      case OrderStatus.completed:
      case OrderStatus.rejected:
        return const SizedBox.shrink();
    }
  }
}

/// Square call button used on the buyer-side order tiles. Kept local to
/// this file so the farmer-side equivalent can diverge without coupling.
class _CallButton extends StatelessWidget {
  const _CallButton({required this.phone});
  final String phone;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => launchDial(context, phone),
        child: const SizedBox(
          width: 48,
          height: 48,
          child: Icon(Icons.phone, color: AppColors.accent),
        ),
      ),
    );
  }
}
