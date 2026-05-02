import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/web_header.dart';
import '../../../data/services/providers.dart';
import '../../updates/presentation/update_check_bootstrap.dart';
import '../providers/buyer_providers.dart';
import '../widgets/buyer_order_card.dart';

/// Buyer (ব্যবসায়ী) home tab — welcome hero + 2x2 stat tiles +
/// active orders list. Directly mirrors the ব্যবসায়ী dashboard mockup.
class BuyerDashboardScreen extends ConsumerWidget {
  const BuyerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    final orders = ref.watch(buyerOrdersProvider).valueOrNull ?? const [];
    final stats = ref.watch(buyerDashboardStatsProvider);

    return UpdateCheckBootstrap(
      child: Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: ResponsiveBody(
          child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            if (!isWebHeaderActive(context)) ...[
              Row(
                children: [
                  Builder(
                    builder: (ctx) => IconButton(
                      icon: const Icon(Icons.menu,
                          color: AppColors.textPrimary),
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                    ),
                  ),
                  const Spacer(),
                  Column(
                    children: [
                      Text(
                        S.appName,
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        S.roleBuyer,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const NotificationBell(),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Text(
              '${S.welcome}, ${me?.name ?? ''}',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              S.todaysTasks,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    icon: Icons.assignment_outlined,
                    iconColor: AppColors.statBlue,
                    bg: AppColors.statBlueBg,
                    value: Bn.d(stats.todayOrders),
                    label: S.todaysOrders,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    icon: Icons.local_shipping,
                    iconColor: AppColors.statOrange,
                    bg: AppColors.statOrangeBg,
                    value: Bn.d(stats.inTransport),
                    label: S.inTransport,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    icon: Icons.check_circle,
                    iconColor: AppColors.statGreen,
                    bg: AppColors.statGreenBg,
                    value: Bn.d(stats.completed),
                    label: S.completed,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    iconChild: const Text(
                      '৳',
                      style: TextStyle(
                        color: AppColors.statPurple,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    iconColor: AppColors.statPurple,
                    bg: AppColors.statPurpleBg,
                    value: Bn.taka(stats.todayIncome),
                    label: S.todaysIncome,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SectionHeader(
              title: S.activeOrders,
              onViewAll: () => context.push('/buyer/orders'),
            ),
            const SizedBox(height: 12),
            if (orders.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.inbox_outlined,
                        color: AppColors.textMuted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr(
                          'এখনও কোনো সক্রিয় অর্ডার নেই — মার্কেটপ্লেস থেকে ফসল কিনুন।',
                          'No active orders yet — buy crops from the marketplace.',
                        ),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              )
            else
              ...orders.take(3).map((o) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: BuyerOrderCard(order: o),
                  )),
            const SizedBox(height: 16),
            OrganicButton(
              onPressed: () => context.push('/buyer/marketplace'),
              icon: Icons.storefront,
              label: tr('মার্কেটপ্লেস ব্রাউজ করুন', 'Browse marketplace'),
              size: OrganicButtonSize.large,
              fullWidth: true,
            ),
          ],
        ),
        ),
      ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    this.icon,
    this.iconChild,
    required this.iconColor,
    required this.bg,
    required this.value,
    required this.label,
  }) : assert(icon != null || iconChild != null,
            'Provide either icon or iconChild');

  /// Either a Material icon or a custom widget (e.g. a '৳' text glyph)
  /// shown at the top-left of the tile. iconChild wins when both set.
  final IconData? icon;
  final Widget? iconChild;
  final Color iconColor;
  final Color bg;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          iconChild ?? Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 22),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
