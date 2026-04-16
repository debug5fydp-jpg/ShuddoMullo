import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/crop_icon.dart';
import '../providers/buyer_providers.dart';

/// Marketplace browse for buyers — search bar, crop list with seller
/// location and listed price, tap to view detail / send purchase request.
class MarketplaceBrowseScreen extends ConsumerStatefulWidget {
  const MarketplaceBrowseScreen({super.key});

  @override
  ConsumerState<MarketplaceBrowseScreen> createState() =>
      _MarketplaceBrowseScreenState();
}

class _MarketplaceBrowseScreenState
    extends ConsumerState<MarketplaceBrowseScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final crops = ref.watch(marketplaceProvider).valueOrNull ?? const [];
    final q = _search.text.trim().toLowerCase();
    final filtered = crops.where((c) {
      if (q.isEmpty) return true;
      return c.cropName.toLowerCase().contains(q) ||
          c.variety.toLowerCase().contains(q) ||
          c.location.toLowerCase().contains(q);
    }).toList();

    return AppScaffold(
      title: 'মার্কেটপ্লেস',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: S.searchCrops,
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
              child: Center(
                child: Text(
                  'এই মুহূর্তে কোনো ফসল তালিকাভুক্ত নেই',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...filtered.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _MarketTile(
                    cropId: c.id,
                    cropName: c.cropName,
                    variety: c.variety,
                    quantityKg: c.quantityKg,
                    price: c.listedPricePerKg,
                    location: c.location,
                    fairLow: c.fairPriceLow,
                    fairHigh: c.fairPriceHigh,
                    imageUrl: c.imageUrl,
                  ),
                )),
        ],
      ),
    );
  }
}

class _MarketTile extends StatelessWidget {
  const _MarketTile({
    required this.cropId,
    required this.cropName,
    required this.variety,
    required this.quantityKg,
    required this.price,
    required this.location,
    required this.fairLow,
    required this.fairHigh,
    this.imageUrl,
  });

  final String cropId;
  final String cropName;
  final String variety;
  final double quantityKg;
  final double price;
  final String location;
  final double fairLow;
  final double fairHigh;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.go('/buyer/crop/$cropId'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            if (imageUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CachedNetworkImage(
                  imageUrl: imageUrl!,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  placeholder: (_, __) =>
                      CropIconChip(cropName: cropName, size: 56),
                  errorWidget: (_, __, ___) =>
                      CropIconChip(cropName: cropName, size: 56),
                ),
              )
            else
              CropIconChip(cropName: cropName, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cropName,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(variety,
                      style:
                          const TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 2),
                      Text(location,
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 13)),
                      const SizedBox(width: 12),
                      const Icon(Icons.scale,
                          size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 2),
                      Text(Bn.kg(quantityKg),
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 13)),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '৳${Bn.d(price.round())}/কেজি',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (fairHigh > 0)
                  Text(
                    'ন্যায্য: ৳${Bn.d(fairLow.round())}-${Bn.d(fairHigh.round())}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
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
