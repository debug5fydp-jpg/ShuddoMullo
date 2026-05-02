import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/web_header.dart';
import '../../../data/models/crop.dart';
import '../../../data/services/providers.dart';
import '../../updates/presentation/update_check_bootstrap.dart';
import '../providers/farmer_providers.dart';
import '../widgets/fair_price_banner.dart';
import '../widgets/farmer_crop_card.dart';

/// The farmer home tab — matches the "ShuddhoMullo কৃষক ড্যাশবোর্ড" mockup.
/// Top banner shows today's fair-price range, two stat cards (estimated
/// profit + waiting orders), then the farmer's active crop list.
class FarmerDashboardScreen extends ConsumerWidget {
  const FarmerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    final crops = ref.watch(farmerCropsProvider).valueOrNull ?? const [];
    final pending = ref.watch(farmerPendingOrderCountProvider);
    final estProfit = ref.watch(farmerEstimatedProfitProvider);

    // Pick a "featured" crop for the banner — prefer one with a real
    // fair-price already computed, else the most recent crop. If the
    // farmer has added zero crops, we skip the banner entirely rather
    // than filling it with fabricated data (the previous placeholder
    // had a hardcoded "বোরো ধান" with invented ৳27-30 numbers).
    final Crop? firstWithPrice = () {
      for (final c in crops) {
        if (c.fairPriceLow > 0) return c;
      }
      return null;
    }();
    final Crop? featured =
        firstWithPrice ?? (crops.isNotEmpty ? crops.first : null);

    return UpdateCheckBootstrap(
      child: Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: ResponsiveBody(
          child: RefreshIndicator(
          onRefresh: () async {
            // Stream-based providers, so refresh is essentially a no-op —
            // but RefreshIndicator makes the dashboard feel responsive.
            await Future<void>.delayed(const Duration(milliseconds: 300));
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              // Top row mirrors the buyer dashboard: drawer button on the
              // left and the notification bell on the right. Bell routes
              // to the shared inbox and wears an unread-count badge. On
              // desktop web the WebHeader supplies both, so we hide the
              // duplicate row here.
              if (!isWebHeaderActive(context))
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
                    const NotificationBell(),
                  ],
                ),
              _Header(
                farmerName: me?.name ?? tr('কৃষক', 'Farmer'),
                village: me?.village ?? '',
              ),
              const SizedBox(height: 16),
              if (featured != null && featured.fairPriceLow > 0) ...[
                FairPriceBanner(
                  cropName: featured.cropName,
                  variety: featured.variety,
                  fairPriceLow: featured.fairPriceLow,
                  fairPriceHigh: featured.fairPriceHigh,
                ),
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      iconChild: const Text(
                        '৳',
                        style: TextStyle(
                          color: AppColors.accentLight,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                      iconColor: AppColors.accentLight,
                      iconBg: AppColors.accentBg,
                      value: Bn.d(estProfit.round().toString().replaceAllMapped(
                          RegExp(r'(\d)(?=(\d{3})+$)'),
                          (m) => '${m[1]},')),
                      label: S.estimatedProfit,
                      subLabel: tr('টাকা', 'Tk'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MiniStat(
                      icon: Icons.access_time,
                      iconColor: AppColors.statOrange,
                      iconBg: AppColors.statOrangeBg,
                      value: Bn.d(pending),
                      label: S.waitingOrders,
                      subLabel: tr('টি', ''),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SectionHeader(
                title: S.myActiveCrops,
                onViewAll: () => context.push('/farmer/crops'),
              ),
              const SizedBox(height: 12),
              if (crops.isEmpty)
                _EmptyCrops(onAdd: () => context.push('/farmer/add-crop'))
              else
                ...crops.take(3).map((c) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: FarmerCropCard(
                        crop: c,
                        onTap: () =>
                            context.push('/farmer/price?cropId=${c.id}'),
                        onAddCost: () =>
                            context.push('/farmer/add-cost?cropId=${c.id}'),
                        onSell: () => context.push(
                            '/farmer/sell?cropId=${c.id}'),
                      ),
                    )),
              const SizedBox(height: 8),
              const _QuickActionsHeader(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.add_circle_outline,
                      label: S.addCrop,
                      onTap: () => context.push('/farmer/add-crop'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.shopping_cart_outlined,
                      label: S.newOffer,
                      onTap: () => context.push('/farmer/orders'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ),
      ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.farmerName, required this.village});
  final String farmerName;
  final String village;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.eco, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.appName,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  tr('কৃষক ড্যাশবোর্ড', 'Farmer dashboard'),
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                farmerName,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (village.isNotEmpty)
                Text(
                  tr('গ্রাম: $village', 'Village: $village'),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    this.icon,
    this.iconChild,
    required this.iconColor,
    required this.iconBg,
    required this.value,
    required this.label,
    this.subLabel,
  }) : assert(icon != null || iconChild != null,
            'Provide either icon or iconChild');

  /// Material icon shown in the tinted square. Ignored when [iconChild]
  /// is set — useful when a text glyph (e.g. the Taka ৳ sign) suits the
  /// stat better than any packaged icon.
  final IconData? icon;
  final Widget? iconChild;
  final Color iconColor;
  final Color iconBg;
  final String value;
  final String label;
  final String? subLabel;

  @override
  Widget build(BuildContext context) {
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
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: iconChild ?? Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          if (subLabel != null)
            Text(
              subLabel!,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickActionsHeader extends StatelessWidget {
  const _QuickActionsHeader();

  @override
  Widget build(BuildContext context) {
    return Text(
      tr('দ্রুত কাজ', 'Quick actions'),
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(
      {required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.accentBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.accent),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCrops extends StatelessWidget {
  const _EmptyCrops({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.grass, size: 48, color: AppColors.textMuted),
          const SizedBox(height: 12),
          Text(
            tr('এখনও কোনো ফসল যোগ করা হয়নি', 'No crops added yet'),
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          OrganicButton(
            onPressed: onAdd,
            icon: Icons.add,
            label: S.addCrop,
          ),
        ],
      ),
    );
  }
}
