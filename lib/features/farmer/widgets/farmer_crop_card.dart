import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../data/models/crop.dart';

/// Crop tile shown on the farmer dashboard. Three stats row (jomi /
/// khoroch/kg / bajar dor) and two CTAs (add cost + sell).
class FarmerCropCard extends StatelessWidget {
  const FarmerCropCard({
    super.key,
    required this.crop,
    required this.onAddCost,
    required this.onSell,
    required this.onTap,
  });

  final Crop crop;
  final VoidCallback onAddCost;
  final VoidCallback onSell;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (crop.imageUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CachedNetworkImage(
                      imageUrl: crop.imageUrl!,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          CropIconChip(cropName: crop.cropName),
                      errorWidget: (_, __, ___) =>
                          CropIconChip(cropName: crop.cropName),
                    ),
                  )
                else
                  CropIconChip(cropName: crop.cropName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        crop.cropName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        crop.variety,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (crop.qualityLabel != null) _QualityChip(crop.qualityLabel!),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    label: tr('জমি', 'Land'),
                    value: Bn.acres(crop.landAcres),
                  ),
                ),
                Expanded(
                  child: _Stat(
                    label: S.costPerKg,
                    value: '${Bn.d(crop.costPerKg.round())} ${tr('টাকা', 'Tk')}',
                  ),
                ),
                Expanded(
                  child: _Stat(
                    label: tr('বাজার দর', 'Market rate'),
                    value: crop.fairPriceLow > 0
                        ? '${Bn.d(crop.fairPriceLow.round())}-${Bn.d(crop.fairPriceHigh.round())}'
                        : '—',
                    valueColor: AppColors.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OrganicButton(
                    onPressed: onAddCost,
                    label: tr('খরচ যোগ করুন', 'Add cost'),
                    icon: Icons.add_chart,
                    variant: OrganicButtonVariant.secondary,
                    size: OrganicButtonSize.small,
                    fullWidth: true,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OrganicButton(
                    onPressed: onSell,
                    label: tr('বিক্রয় করুন', 'Sell'),
                    icon: Icons.storefront,
                    size: OrganicButtonSize.small,
                    fullWidth: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppColors.textPrimary,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}

class _QualityChip extends StatelessWidget {
  const _QualityChip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (label) {
      'ভালো' => (AppColors.accentBg, AppColors.accent),
      'মাঝারি' => (AppColors.statusPendingBg, AppColors.statusDiscussion),
      _ => (AppColors.statusRejectedBg, AppColors.error),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
