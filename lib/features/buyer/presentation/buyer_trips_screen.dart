import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../data/models/trip.dart';
import '../providers/trip_providers.dart';

/// Trips tab — lists every trip the signed-in buyer has planned, ordered
/// by date (newest first). Tap a card to edit it; use the primary CTA to
/// create a new one. Mirrors the "ট্রিপ #02 / শুরু: 2:00 PM" card layout
/// from the middleman mockups.
class BuyerTripsScreen extends ConsumerWidget {
  const BuyerTripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripsAsync = ref.watch(buyerTripsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            // Header — keeps the same brand row the other buyer tabs use.
            Row(
              children: [
                Builder(
                  builder: (ctx) => IconButton(
                    icon: const Icon(Icons.menu),
                    onPressed: () => Scaffold.of(ctx).openDrawer(),
                  ),
                ),
                const Spacer(),
                Column(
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
                const NotificationBell(),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              S.todaysTrips,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              S.transportPlan,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            // Primary CTA — matches the floating "+" icon on the mockup
            // but rendered inline so it stays visible even with no data.
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.textOnPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => context.push('/buyer/trips/add'),
                icon: const Icon(Icons.add),
                label: Text(
                  tr('নতুন ট্রিপ তৈরি করুন', 'Create new trip'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 16),
            tripsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => _EmptyOrError(
                icon: Icons.error_outline,
                text: S.somethingWrong,
              ),
              data: (trips) {
                if (trips.isEmpty) {
                  return _EmptyOrError(
                    icon: Icons.local_shipping_outlined,
                    text: tr(
                      'এখনো কোনো ট্রিপ নেই — উপরের বাটন থেকে একটি তৈরি করুন।',
                      'No trips yet — create one from the button above.',
                    ),
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < trips.length; i++) ...[
                      _TripCard(index: i + 1, trip: trips[i]),
                      const SizedBox(height: 14),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyOrError extends StatelessWidget {
  const _EmptyOrError({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.index, required this.trip});

  final int index;
  final Trip trip;

  (Color, Color, String) get _statusStyle => switch (trip.status) {
        TripStatus.planned => (
            AppColors.textMuted,
            AppColors.background,
            S.notStarted,
          ),
        TripStatus.inProgress => (
            AppColors.statOrange,
            AppColors.statOrangeBg,
            S.running,
          ),
        TripStatus.completed => (
            AppColors.statusCompleted,
            AppColors.statusCompletedBg,
            S.completed,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final running = trip.status == TripStatus.inProgress;
    final (statusColor, statusBg, statusLabel) = _statusStyle;

    return InkWell(
      onTap: () => context.push('/buyer/trips/edit/${trip.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
                    color:
                        running ? AppColors.statOrange : AppColors.statBlue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${S.trip} #${Bn.d(index.toString().padLeft(2, '0'))} · ${trip.title}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        formatDateBn(trip.date),
                        style: const TextStyle(
                            color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                _Chip(label: statusLabel, color: statusColor, bg: statusBg),
              ],
            ),
            const SizedBox(height: 12),
            if (trip.regions.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in trip.regions)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.accentBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on,
                              size: 14, color: AppColors.accent),
                          const SizedBox(width: 4),
                          Text(
                            r,
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            if (trip.plannedCropNames.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                trip.plannedCropNames.join(' · '),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.account_balance_wallet_outlined,
                    size: 18, color: AppColors.statPurple),
                const SizedBox(width: 6),
                Text(
                  '${tr('বাজেট', 'Budget')}: ${Bn.taka(trip.budget)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ],
        ),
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
