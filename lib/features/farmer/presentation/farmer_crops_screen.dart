import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../providers/farmer_providers.dart';
import '../widgets/farmer_crop_card.dart';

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
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.go('/farmer/add-crop'),
              icon: const Icon(Icons.add),
              label: const Text(S.addCrop),
            ),
          ),
          const SizedBox(height: 16),
          if (crops.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                child: Text(
                  'এখনও কোনো ফসল যোগ করা হয়নি',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...crops.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FarmerCropCard(
                    crop: c,
                    onTap: () =>
                        context.go('/farmer/price?cropId=${c.id}'),
                    onAddCost: () =>
                        context.go('/farmer/add-cost?cropId=${c.id}'),
                    onSell: () =>
                        context.go('/farmer/sell?cropId=${c.id}'),
                  ),
                )),
        ],
      ),
    );
  }
}
