import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../data/services/providers.dart';
import '../providers/farmer_providers.dart';

/// The "মূল্য তথ্য" screen from the mockups. Shows the selected crop,
/// my cost/kg (red), SM fair price (green), today's market price (blue),
/// and a gradient profit-calc card with two CTAs.
class FarmerPriceScreen extends ConsumerWidget {
  const FarmerPriceScreen({super.key, this.cropId});

  final String? cropId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final crops = ref.watch(farmerCropsProvider).valueOrNull ?? const [];
    // Fall back to the first active crop when no id is passed in (useful
    // for the bottom-nav shortcut to Price tab).
    final crop = cropId == null
        ? (crops.isNotEmpty ? crops.first : null)
        : crops.where((c) => c.id == cropId).cast<dynamic>().firstOrNull;

    if (crop == null) {
      return AppScaffold(
        title: tr('মূল্য তথ্য', 'Price info'),
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Center(
            child: Text(
              tr(
                'ফসল যোগ করুন ও খরচ দিন — তারপর ন্যায্য মূল্য দেখুন।',
                'Add a crop and enter costs — then see the fair price.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      );
    }

    final fairService = ref.read(fairPriceServiceProvider);
    // For the "If you sell at market price…" preview the mockup uses the
    // current market price (defaults to fair-price midpoint when market is
    // unset in the draft data).
    final marketPrice = crop.marketPrice > 0
        ? crop.marketPrice
        : ((crop.fairPriceLow + crop.fairPriceHigh) / 2);
    final preview = fairService.previewProfitAt(
      sellPricePerKg: marketPrice,
      costPerKg: crop.costPerKg,
      totalYieldKg: crop.expectedYieldKg,
    );

    return AppScaffold(
      title: tr('মূল্য তথ্য', 'Price info'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Crop identity card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.accentBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.accentLight, width: 1.5),
            ),
            child: Row(
              children: [
                CropIconChip(cropName: crop.cropName, size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        crop.cropName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        crop.variety,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _PriceTile(
            accent: AppColors.error,
            accentBg: AppColors.statusRejectedBg,
            title: S.myCostPerKg,
            icon: Icons.calculate_outlined,
            main: Bn.d(crop.costPerKg.round()),
            trailing: tr('টাকা/কেজি', 'Tk/kg'),
            mainColor: AppColors.error,
          ),
          const SizedBox(height: 14),
          _PriceTile(
            accent: AppColors.accentLight,
            accentBg: AppColors.accentBg,
            title: S.fairPrice,
            icon: Icons.verified_outlined,
            main: '${Bn.d(crop.fairPriceLow.round())}-${Bn.d(crop.fairPriceHigh.round())}',
            trailing: tr('টাকা/কেজি', 'Tk/kg'),
            mainColor: AppColors.accentLight,
          ),
          const SizedBox(height: 14),
          _PriceTile(
            accent: AppColors.statBlue,
            accentBg: AppColors.statBlueBg,
            title: S.marketPrice,
            icon: Icons.storefront_outlined,
            main: Bn.d(marketPrice.round()),
            trailing: tr('টাকা/কেজি (কাছাকাছি বাজার)', 'Tk/kg (nearby market)'),
            mainColor: AppColors.statBlue,
          ),
          const SizedBox(height: 16),
          // Profit calculation banner — dark-green gradient with highlighted
          // total profit. Matches the mockup's "লাভের হিসাব" card.
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.accent, AppColors.primary],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.lightbulb_outline, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      S.profitCalc,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  tr(
                    'যদি আপনি ${Bn.d(marketPrice.round())} টাকা/কেজি দরে বিক্রয় করেন:',
                    'If you sell at ${Bn.d(marketPrice.round())} Tk/kg:',
                  ),
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${S.profitPerKg}: ',
                            style: TextStyle(color: Colors.white),
                          ),
                          Text(
                            '${Bn.d(preview.profitPerKg.round())} ${tr('টাকা', 'Tk')}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            '${S.totalYield}: ',
                            style: TextStyle(color: Colors.white),
                          ),
                          Text(
                            Bn.kg(crop.expectedYieldKg),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${S.totalProfit}: ${Bn.taka(preview.totalProfit)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  // Tight padding + 13 sp so the full "মূল্য সতর্কতা
                  // সেট করুন" label fits on one line inside the
                  // half-width Expanded slot next to the Sell button.
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () =>
                      _showAlertSnack(context, crop.cropName),
                  child: Text(
                    S.setPriceAlert,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () =>
                      context.push('/farmer/sell?cropId=${crop.id}'),
                  child: Text(
                    S.sellNow,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAlertSnack(BuildContext context, String cropName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr(
          '$cropName-এর মূল্য সতর্কতা সেট করা হয়েছে।',
          'Price alert set for $cropName.',
        )),
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

class _PriceTile extends StatelessWidget {
  const _PriceTile({
    required this.accent,
    required this.accentBg,
    required this.title,
    required this.icon,
    required this.main,
    required this.trailing,
    required this.mainColor,
  });

  final Color accent;
  final Color accentBg;
  final String title;
  final IconData icon;
  final String main;
  final String trailing;
  final Color mainColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.4), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: accentBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: accent, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            main,
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: mainColor,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            trailing,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
