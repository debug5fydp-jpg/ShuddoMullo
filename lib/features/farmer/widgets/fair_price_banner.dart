import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';

/// The prominent "আজকের ন্যায্য মূল্য" banner from the farmer dashboard —
/// mint-tinted card with a trend icon and the fair-price range in large
/// green type.
class FairPriceBanner extends StatelessWidget {
  const FairPriceBanner({
    super.key,
    required this.cropName,
    required this.variety,
    required this.fairPriceLow,
    required this.fairPriceHigh,
  });

  final String cropName;
  final String variety;
  final double fairPriceLow;
  final double fairPriceHigh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accentLight, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  S.todaysFairPrice,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
              Icon(Icons.trending_up,
                  color: AppColors.accentLight, size: 22),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$cropName${variety.isNotEmpty ? '  $variety' : ''}',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${Bn.d(fairPriceLow.round())}–${Bn.d(fairPriceHigh.round())}',
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accentLight,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                tr('টাকা/কেজি', 'Tk/kg'),
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
