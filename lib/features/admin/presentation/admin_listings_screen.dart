import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/crop_icon.dart';
import '../providers/admin_providers.dart';

/// Admin-side marketplace listing table. Tapping a tile drills into
/// `AdminListingDetailScreen` where admin can inspect + delete / mark-sold.
///
/// An in-memory search bar filters the already-loaded stream by crop name,
/// variety, or location — `adminCropsStreamProvider` is capped at 200 docs
/// so no Firestore round-trip is needed.
class AdminListingsScreen extends ConsumerStatefulWidget {
  const AdminListingsScreen({super.key});

  @override
  ConsumerState<AdminListingsScreen> createState() =>
      _AdminListingsScreenState();
}

class _AdminListingsScreenState extends ConsumerState<AdminListingsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final crops = ref.watch(adminCropsStreamProvider).valueOrNull ?? const [];
    final q = _search.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? crops
        : crops.where((c) {
            return c.cropName.toLowerCase().contains(q) ||
                c.variety.toLowerCase().contains(q) ||
                c.location.toLowerCase().contains(q);
          }).toList();

    return AppScaffold(
      title: S.allListings,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: tr('ফসল, জাত বা এলাকা', 'Crop, variety or area'),
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          if (crops.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(
                child: Text(
                  S.noData,
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ),
            )
          else if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 60),
              child: Center(
                child: Text(
                  tr('কোনো লিস্টিং পাওয়া যায়নি', 'No listings found'),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            Column(
              children: filtered.map((c) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => context.push('/admin/listings/${c.id}'),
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
                                Text(
                                  c.cropName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  '${c.variety}  •  ${Bn.kg(c.quantityKg)}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '৳${Bn.d(c.listedPricePerKg.round())}/${tr('কেজি', 'kg')}',
                                style: const TextStyle(
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Icon(
                                Icons.chevron_right,
                                color: AppColors.textMuted,
                                size: 20,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
