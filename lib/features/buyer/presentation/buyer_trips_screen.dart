import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/order.dart';
import '../providers/buyer_providers.dart';

/// Trips tab — groups buyer orders into trip cards by rough pickup window.
/// The first card with status `transport` is highlighted as "চলমান";
/// others show start time and a "start trip" CTA.
class BuyerTripsScreen extends ConsumerWidget {
  const BuyerTripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(buyerOrdersProvider).valueOrNull ?? const [];

    // Group orders into trips by pickup hour. Cheap heuristic that makes the
    // demo behave sensibly without requiring a real trip-planning backend.
    final grouped = <String, List<PurchaseOrder>>{};
    for (final o in orders) {
      if (o.status == OrderStatus.completed) continue;
      final k = o.pickupAt != null ? formatTime12(o.pickupAt!) : 'অনির্ধারিত';
      (grouped[k] ??= []).add(o);
    }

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
                        style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
                const Spacer(),
                const Icon(Icons.notifications_none),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              S.todaysTrips,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const Text(
              S.transportPlan,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            if (grouped.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.local_shipping_outlined,
                        color: AppColors.textMuted),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'আজকের জন্য কোনো ট্রিপ পরিকল্পিত নেই।',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._buildTripCards(grouped),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  List<Widget> _buildTripCards(Map<String, List<PurchaseOrder>> grouped) {
    final keys = grouped.keys.toList();
    final widgets = <Widget>[];
    for (var i = 0; i < keys.length; i++) {
      final list = grouped[keys[i]]!;
      final running = list.any((o) => o.status == OrderStatus.transport);
      widgets.add(_TripCard(
        index: i + 1,
        startLabel: keys[i],
        orders: list,
        running: running,
      ));
      widgets.add(const SizedBox(height: 14));
    }
    return widgets;
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.index,
    required this.startLabel,
    required this.orders,
    required this.running,
  });

  final int index;
  final String startLabel;
  final List<PurchaseOrder> orders;
  final bool running;

  @override
  Widget build(BuildContext context) {
    final totalKg = orders.fold<double>(0, (s, o) => s + o.quantityKg);
    final origin = orders.first.farmerLocation.isNotEmpty
        ? orders.first.farmerLocation
        : 'কৃষক';
    final dest = orders.first.buyerLocation.isNotEmpty
        ? orders.first.buyerLocation
        : 'বাজার';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: running ? AppColors.statOrange : AppColors.border,
          width: running ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: running
                      ? AppColors.statOrangeBg
                      : AppColors.statBlueBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.local_shipping,
                  color: running ? AppColors.statOrange : AppColors.statBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${S.trip} #${Bn.d(index.toString().padLeft(2, '0'))}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'শুরু: $startLabel',
                      style:
                          const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              _Chip(
                label: running ? S.running : S.notStarted,
                color: running ? AppColors.statOrange : AppColors.textMuted,
                bg: running
                    ? AppColors.statOrangeBg
                    : AppColors.background,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on,
                        size: 18, color: AppColors.accent),
                    const SizedBox(width: 6),
                    Text(origin,
                        style:
                            const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Container(
                    height: 16,
                    width: 2,
                    margin: const EdgeInsets.only(left: 8),
                    color: AppColors.border,
                  ),
                ),
                Row(
                  children: [
                    const Icon(Icons.flag,
                        size: 18, color: AppColors.error),
                    const SizedBox(width: 6),
                    Text(dest,
                        style:
                            const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _TripStat(
                  label: S.tabOrders,
                  value: Bn.d(orders.length),
                  color: AppColors.statBlue,
                  bg: AppColors.statBlueBg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TripStat(
                  label: 'কেজি',
                  value: Bn.d(totalKg.round()),
                  color: AppColors.statPurple,
                  bg: AppColors.statPurpleBg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TripStat(
                  label: 'ভ্যান',
                  value: 'ট্রাক',
                  color: AppColors.accent,
                  bg: AppColors.accentBg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    running ? AppColors.statOrange : AppColors.accentLight,
              ),
              onPressed: () {},
              icon: Icon(running
                  ? Icons.my_location
                  : Icons.play_arrow_rounded),
              label: Text(running ? S.trackTrip : S.startTrip),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color, required this.bg});
  final String label;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _TripStat extends StatelessWidget {
  const _TripStat({
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  final String label;
  final String value;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }
}
