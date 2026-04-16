import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/order.dart';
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
                const Icon(Icons.notifications_none),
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

class _BuyerOrderListTile extends StatelessWidget {
  const _BuyerOrderListTile({required this.order});
  final PurchaseOrder order;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.go('/buyer/order/${order.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            CropIconChip(cropName: order.cropName),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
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
                            Text(Bn.kg(order.quantityKg),
                                style: const TextStyle(
                                    color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      StatusChip(status: order.status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          order.farmerName,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_forward,
                          size: 16, color: AppColors.accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          order.buyerName,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        'দর: ৳${Bn.d(order.offeredPricePerKg.round())}/কেজি',
                        style: const TextStyle(
                            color: AppColors.textSecondary),
                      ),
                      const Spacer(),
                      Text(
                        'মার্জিন: ${Bn.taka(order.margin)}',
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
