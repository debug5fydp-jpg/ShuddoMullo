import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/organic_button.dart';
import '../providers/farmer_providers.dart';
import '../widgets/farmer_crop_card.dart';

// Full crop list: unlike the farmer dashboard, tapping a card here routes
// into the edit flow. The trailing pencil icon hints at that affordance.

/// Full crop list for the farmer (reached via the "সব দেখুন" link from the
/// dashboard). Same card UI as the dashboard, unbounded.
class FarmerCropsScreen extends ConsumerWidget {
  const FarmerCropsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final crops = ref.watch(farmerCropsProvider).valueOrNull ?? const [];
    return AppScaffold(
      title: S.myActiveCrops,
      child: Column(
        children: [
          OrganicButton(
            onPressed: () => context.push('/farmer/add-crop'),
            icon: Icons.add,
            label: S.addCrop,
            size: OrganicButtonSize.large,
            fullWidth: true,
          ),
          const SizedBox(height: 16),
          if (crops.isEmpty)
            Padding(
              padding: const EdgeInsets.all(40),
              child: Center(
                child: Text(
                  tr('এখনও কোনো ফসল যোগ করা হয়নি', 'No crops added yet'),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...crops.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Stack(
                    children: [
                      FarmerCropCard(
                        crop: c,
                        onTap: () =>
                            context.push('/farmer/crop/${c.id}/edit'),
                        onAddCost: () =>
                            context.push('/farmer/add-cost?cropId=${c.id}'),
                        onSell: () =>
                            context.push('/farmer/sell?cropId=${c.id}'),
                      ),
                      // Small pencil overlay to signal the tile is
                      // tappable-to-edit. Ignores pointer events so the
                      // underlying card InkWell still receives taps.
                      const Positioned(
                        top: 10,
                        right: 10,
                        child: IgnorePointer(
                          child: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}
