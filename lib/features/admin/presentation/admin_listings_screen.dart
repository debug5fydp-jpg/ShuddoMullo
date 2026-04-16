import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../data/services/providers.dart';

class AdminListingsScreen extends ConsumerWidget {
  const AdminListingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final crops = ref
            .watch(StreamProvider.autoDispose((ref) =>
                ref.watch(cropRepositoryProvider).watchMarketplace(limit: 200)))
            .valueOrNull ??
        const [];
    return AppScaffold(
      title: S.allListings,
      child: Column(
        children: crops.map((c) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  CropIconChip(cropName: c.cropName),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.cropName,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 15)),
                        Text('${c.variety}  •  ${Bn.kg(c.quantityKg)}',
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 13)),
                      ],
                    ),
                  ),
                  Text('৳${Bn.d(c.listedPricePerKg.round())}/কেজি',
                      style: const TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
