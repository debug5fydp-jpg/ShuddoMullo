import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../core/widgets/notification_bell.dart';
import '../providers/buyer_providers.dart';

/// "বাজার দর" tab — aggregates marketplace crops into per-crop market
/// snapshots (local price, fair range, average margin by route). The
/// mockup style uses three tinted boxes per card.
class BuyerMarketScreen extends ConsumerWidget {
  const BuyerMarketScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final crops = ref.watch(marketplaceProvider).valueOrNull ?? const [];
    // Group by crop name for the aggregated view.
    final byName = <String, List<dynamic>>{};
    for (final c in crops) {
      (byName[c.cropName] ??= []).add(c);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Builder(
                  builder: (ctx) => IconButton(
                    icon: const Icon(Icons.menu),
                    onPressed: () => Scaffold.of(ctx).openDrawer(),
                  ),
                ),
                const Spacer(),
                Column(
                  children: [
                    Text(S.appName,
                        style: TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w800,
                        )),
                    Text(S.roleBuyer,
                        style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
                const Spacer(),
                const NotificationBell(),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              S.marketRates,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _dropdown(label: S.allCrops)),
                const SizedBox(width: 10),
                Expanded(child: _dropdown(label: S.allAreas)),
              ],
            ),
            const SizedBox(height: 16),
            if (byName.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Text(
                      tr('কোনো বাজার দর পাওয়া যায়নি', 'No market rates found'),
                      style: const TextStyle(color: AppColors.textSecondary)),
                ),
              )
            else
              ...byName.entries.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _MarketCard(
                      cropName: e.key,
                      crops: e.value,
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  Widget _dropdown({required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const Icon(Icons.keyboard_arrow_down),
        ],
      ),
    );
  }
}

class _MarketCard extends StatelessWidget {
  const _MarketCard({required this.cropName, required this.crops});
  final String cropName;
  final List<dynamic> crops;

  double get avgLocal {
    if (crops.isEmpty) return 0;
    final sum = crops.fold<double>(0, (s, c) => s + (c.marketPrice as double));
    return sum / crops.length;
  }

  double get avgFairLow {
    if (crops.isEmpty) return 0;
    return crops.fold<double>(0, (s, c) => s + (c.fairPriceLow as double)) /
        crops.length;
  }

  double get avgFairHigh {
    if (crops.isEmpty) return 0;
    return crops.fold<double>(
            0, (s, c) => s + (c.fairPriceHigh as double)) /
        crops.length;
  }

  double get margin => avgLocal - avgFairLow;

  String get route {
    final origin = crops.first.location as String;
    return origin.isNotEmpty
        ? '$origin→${tr('ঢাকা', 'Dhaka')}'
        : tr('বাজার রুট', 'Market route');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
            children: [
              CropIconChip(cropName: cropName),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cropName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      S.todaysRates,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _RateBox(
                  label: S.localMarket,
                  value: '৳${Bn.d(avgLocal.round())}/${tr('কেজি', 'kg')}',
                  bg: AppColors.statBlueBg,
                  fg: AppColors.statBlue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _RateBox(
                  label: S.fairRate,
                  value:
                      '৳${Bn.d(avgFairLow.round())}-${Bn.d(avgFairHigh.round())}/${tr('কেজি', 'kg')}',
                  bg: AppColors.accentBg,
                  fg: AppColors.accentLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.statPurpleBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${S.averageMargin} ($route)',
                    style: const TextStyle(color: AppColors.statPurple),
                  ),
                ),
                Text(
                  '৳${Bn.d(margin.abs().round())}/${tr('কেজি', 'kg')}',
                  style: const TextStyle(
                    color: AppColors.statPurple,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RateBox extends StatelessWidget {
  const _RateBox({
    required this.label,
    required this.value,
    required this.bg,
    required this.fg,
  });
  final String label;
  final String value;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(color: fg.withValues(alpha: 0.8))),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: fg,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
