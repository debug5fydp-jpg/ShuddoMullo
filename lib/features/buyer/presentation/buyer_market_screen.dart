import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../core/widgets/web_header.dart';
import '../../../data/services/providers.dart';
import '../providers/buyer_providers.dart';

/// "বাজার দর" tab — aggregates marketplace crops into per-crop market
/// snapshots (local price, fair range, average margin by route). The
/// mockup style uses three tinted boxes per card.
class BuyerMarketScreen extends ConsumerStatefulWidget {
  const BuyerMarketScreen({super.key});

  @override
  ConsumerState<BuyerMarketScreen> createState() => _BuyerMarketScreenState();
}

class _BuyerMarketScreenState extends ConsumerState<BuyerMarketScreen> {
  String? _cropFilter; // null → all crops
  String? _areaFilter; // null → all areas

  @override
  Widget build(BuildContext context) {
    final crops = ref.watch(marketplaceProvider).valueOrNull ?? const [];

    // Distinct dropdown options drawn from whatever's currently listed.
    final cropOptions = <String>{
      for (final c in crops)
        if ((c.cropName as String).trim().isNotEmpty) c.cropName.trim(),
    }.toList()
      ..sort();
    final areaOptions = <String>{
      for (final c in crops)
        if ((c.location as String).trim().isNotEmpty) c.location.trim(),
    }.toList()
      ..sort();

    // Apply filters before grouping so the aggregate card only rolls up
    // listings the user actually selected.
    final filtered = crops.where((c) {
      if (_cropFilter != null && c.cropName != _cropFilter) return false;
      if (_areaFilter != null && c.location != _areaFilter) return false;
      return true;
    }).toList();

    final byName = <String, List<dynamic>>{};
    for (final c in filtered) {
      (byName[c.cropName] ??= []).add(c);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: ResponsiveBody(
          child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!isWebHeaderActive(context)) ...[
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
                          style:
                              TextStyle(color: AppColors.textSecondary)),
                    ],
                  ),
                  const Spacer(),
                  const NotificationBell(),
                ],
              ),
              const SizedBox(height: 8),
            ],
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
                Expanded(
                  child: _dropdown(
                    label: _cropFilter ?? S.allCrops,
                    active: _cropFilter != null,
                    onTap: () => _pickFilter(
                      title: S.allCrops,
                      options: cropOptions,
                      current: _cropFilter,
                      onPicked: (v) => setState(() => _cropFilter = v),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _dropdown(
                    label: _areaFilter ?? S.allAreas,
                    active: _areaFilter != null,
                    onTap: () => _pickFilter(
                      title: S.allAreas,
                      options: areaOptions,
                      current: _areaFilter,
                      onPicked: (v) => setState(() => _areaFilter = v),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (byName.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.insights_outlined,
                          size: 48, color: AppColors.textMuted),
                      const SizedBox(height: 12),
                      Text(
                        crops.isEmpty
                            ? tr('কোনো বাজার দর পাওয়া যায়নি',
                                'No market rates yet')
                            : tr('আপনার ফিল্টারের সাথে মিলছে না',
                                'Nothing matches your filters'),
                        textAlign: TextAlign.center,
                        style:
                            const TextStyle(color: AppColors.textSecondary),
                      ),
                      if (_cropFilter != null || _areaFilter != null) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => setState(() {
                            _cropFilter = null;
                            _areaFilter = null;
                          }),
                          icon: const Icon(Icons.filter_alt_off_outlined),
                          label: Text(
                              tr('ফিল্টার রিসেট করুন', 'Reset filters')),
                        ),
                      ],
                    ],
                  ),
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
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: active ? AppColors.accentBg : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? AppColors.accent : AppColors.textPrimary,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down,
              color: active ? AppColors.accent : AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  /// Bottom-sheet list of options. `null` stands for "show all" so the
  /// user can clear a filter from the same picker.
  Future<void> _pickFilter({
    required String title,
    required List<String> options,
    required String? current,
    required ValueChanged<String?> onPicked,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (options.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    tr('এই মুহূর্তে কোনো লিস্টিং নেই',
                        'No listings at the moment'),
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else ...[
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      RadioListTile<String?>(
                        value: null,
                        groupValue: current,
                        activeColor: AppColors.accent,
                        title: Text(
                          title, // "সব ফসল" / "সব এলাকা" — reset option
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onChanged: (v) {
                          onPicked(v);
                          Navigator.of(ctx).pop();
                        },
                      ),
                      for (final opt in options)
                        RadioListTile<String?>(
                          value: opt,
                          groupValue: current,
                          activeColor: AppColors.accent,
                          title: Text(opt),
                          onChanged: (v) {
                            onPicked(v);
                            Navigator.of(ctx).pop();
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _MarketCard extends ConsumerWidget {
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

  /// Route label showing the farmer's origin on the left and the
  /// signed-in buyer's own village/union on the right. Used to read
  /// `origin → Dhaka` for everyone — the destination is now pulled
  /// from the buyer's profile so it reflects where *they* are
  /// actually taking the crop.
  String _routeFor(String? destination) {
    final origin = crops.first.location as String;
    final dest = (destination ?? '').trim();
    if (origin.isEmpty && dest.isEmpty) {
      return tr('বাজার রুট', 'Market route');
    }
    if (dest.isEmpty) return origin;
    if (origin.isEmpty) return dest;
    return '$origin→$dest';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    // Prefer the buyer's village, fall back to union if the village is
    // empty (some older accounts only filled the union field).
    final destination = (me?.village.isNotEmpty ?? false)
        ? me!.village
        : (me?.union ?? '');
    final route = _routeFor(destination);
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
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.push(
                '/buyer/marketplace?crop=${Uri.encodeComponent(cropName)}',
              ),
              icon: const Icon(Icons.shopping_cart_outlined, size: 18),
              label: Text(tr('দেখুন ও ক্রয় করুন', 'View & buy listings')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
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
