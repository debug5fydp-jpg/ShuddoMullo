import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../core/widgets/organic_button.dart';
import '../providers/buyer_providers.dart';

/// Sort options for the marketplace browse screen.
enum _SortOption { newest, priceAsc, priceDesc, quantityDesc }

extension on _SortOption {
  String get label => switch (this) {
        _SortOption.newest => tr('নতুন আগে', 'Newest first'),
        _SortOption.priceAsc =>
          tr('দাম: কম থেকে বেশি', 'Price: low to high'),
        _SortOption.priceDesc =>
          tr('দাম: বেশি থেকে কম', 'Price: high to low'),
        _SortOption.quantityDesc =>
          tr('পরিমাণ: বেশি আগে', 'Quantity: most first'),
      };
}

/// Marketplace browse for buyers — search bar, crop list with seller
/// location and listed price, tap to view detail / send purchase request.
///
/// [initialCropFilter] is an optional seed used when the user arrives here
/// from the market-rates screen ("View & buy listings" CTA) — the in-memory
/// crop chip filter starts with that value applied.
class MarketplaceBrowseScreen extends ConsumerStatefulWidget {
  const MarketplaceBrowseScreen({super.key, this.initialCropFilter});

  final String? initialCropFilter;

  @override
  ConsumerState<MarketplaceBrowseScreen> createState() =>
      _MarketplaceBrowseScreenState();
}

class _MarketplaceBrowseScreenState
    extends ConsumerState<MarketplaceBrowseScreen> {
  final _search = TextEditingController();
  final _minPrice = TextEditingController();
  final _maxPrice = TextEditingController();

  _SortOption _sort = _SortOption.newest;
  String? _cropFilter; // null = all
  String? _locationFilter; // null = all
  bool _priceExpanded = false;

  @override
  void initState() {
    super.initState();
    // Seed the crop filter when we were launched with an explicit pick
    // (e.g. the "View & buy" button on a market-rate card).
    _cropFilter = widget.initialCropFilter;
  }

  @override
  void dispose() {
    _search.dispose();
    _minPrice.dispose();
    _maxPrice.dispose();
    super.dispose();
  }

  void _resetFilters() {
    setState(() {
      _cropFilter = null;
      _locationFilter = null;
      _minPrice.clear();
      _maxPrice.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final crops = ref.watch(marketplaceProvider).valueOrNull ?? const [];
    final q = _search.text.trim().toLowerCase();

    // Distinct cropName / location values — derived from the full stream so
    // the chip row stays stable even as text search narrows the list.
    final cropNames = <String>{
      for (final c in crops)
        if (c.cropName.trim().isNotEmpty) c.cropName.trim(),
    }.toList()
      ..sort();
    final locations = <String>{
      for (final c in crops)
        if (c.location.trim().isNotEmpty) c.location.trim(),
    }.toList()
      ..sort();

    // Parse price-range inputs; empty = unbounded.
    final minP = double.tryParse(_minPrice.text.trim());
    final maxP = double.tryParse(_maxPrice.text.trim());

    // Apply all filters + sort in memory.
    var filtered = crops.where((c) {
      if (q.isNotEmpty) {
        final matchesQuery = c.cropName.toLowerCase().contains(q) ||
            c.variety.toLowerCase().contains(q) ||
            c.location.toLowerCase().contains(q);
        if (!matchesQuery) return false;
      }
      if (_cropFilter != null && c.cropName.trim() != _cropFilter) {
        return false;
      }
      if (_locationFilter != null && c.location.trim() != _locationFilter) {
        return false;
      }
      if (minP != null && c.buyerPricePerKg < minP) return false;
      if (maxP != null && c.buyerPricePerKg > maxP) return false;
      return true;
    }).toList();

    filtered.sort((a, b) {
      switch (_sort) {
        case _SortOption.newest:
          return b.createdAt.compareTo(a.createdAt);
        case _SortOption.priceAsc:
          return a.buyerPricePerKg.compareTo(b.buyerPricePerKg);
        case _SortOption.priceDesc:
          return b.buyerPricePerKg.compareTo(a.buyerPricePerKg);
        case _SortOption.quantityDesc:
          return b.quantityKg.compareTo(a.quantityKg);
      }
    });

    final activeCount = (_cropFilter != null ? 1 : 0) +
        (_locationFilter != null ? 1 : 0) +
        (minP != null || maxP != null ? 1 : 0);

    return AppScaffold(
      title: tr('মার্কেটপ্লেস', 'Marketplace'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: S.searchCrops,
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),

          // Sort + price-filter toggle row.
          Row(
            children: [
              Expanded(
                child: _SortDropdown(
                  value: _sort,
                  onChanged: (v) => setState(() => _sort = v),
                ),
              ),
              const SizedBox(width: 8),
              _IconToggleButton(
                icon: Icons.price_change_outlined,
                active: _priceExpanded ||
                    (minP != null || maxP != null),
                onTap: () =>
                    setState(() => _priceExpanded = !_priceExpanded),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Crop-type chip row.
          if (cropNames.isNotEmpty) ...[
            _ChipRowLabel(label: tr('ফসল', 'Crop')),
            const SizedBox(height: 6),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _FilterChip(
                    label: S.all,
                    selected: _cropFilter == null,
                    onTap: () => setState(() => _cropFilter = null),
                  ),
                  for (final name in cropNames)
                    _FilterChip(
                      label: name,
                      selected: _cropFilter == name,
                      onTap: () => setState(
                        () => _cropFilter =
                            _cropFilter == name ? null : name,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Location chip row.
          if (locations.isNotEmpty) ...[
            _ChipRowLabel(label: tr('এলাকা', 'Area')),
            const SizedBox(height: 6),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _FilterChip(
                    label: S.all,
                    selected: _locationFilter == null,
                    onTap: () =>
                        setState(() => _locationFilter = null),
                  ),
                  for (final loc in locations)
                    _FilterChip(
                      label: loc,
                      selected: _locationFilter == loc,
                      onTap: () => setState(
                        () => _locationFilter =
                            _locationFilter == loc ? null : loc,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Collapsible price range.
          if (_priceExpanded) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('দাম সীমা (৳/কেজি)', 'Price range (৳/kg)'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _minPrice,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: tr('সর্বনিম্ন', 'Min'),
                            prefixText: '৳ ',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _maxPrice,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: tr('সর্বোচ্চ', 'Max'),
                            prefixText: '৳ ',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Active-filter summary bar.
          if (activeCount > 0) ...[
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.filter_alt,
                      size: 18, color: AppColors.accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${Bn.d(activeCount)} ${tr('ফিল্টার সক্রিয়', 'filters active')}',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: _resetFilters,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Text(
                        tr('রিসেট', 'Reset'),
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 60),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.grass,
                        size: 48, color: AppColors.textMuted),
                    const SizedBox(height: 12),
                    Text(
                      crops.isEmpty
                          // Real empty market — no listings anywhere yet.
                          ? tr(
                              'এই মুহূর্তে কোনো ফসল তালিকাভুক্ত নেই',
                              'No crops listed at the moment',
                            )
                          // Filter squeezed the list to zero — point the
                          // user back to a neutral state so they're not
                          // trapped behind their own filters.
                          : tr(
                              'আপনার ফিল্টারের সাথে মিলছে না',
                              'Nothing matches your filters',
                            ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    if (activeCount > 0 || q.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      OrganicButton(
                        onPressed: () {
                          _search.clear();
                          _resetFilters();
                        },
                        icon: Icons.filter_alt_off_outlined,
                        label: tr('ফিল্টার রিসেট করুন', 'Reset filters'),
                        variant: OrganicButtonVariant.secondary,
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            // Responsive grid — 1 column on phones, 2 on tablets, 3 on
            // most laptops, 4 on wide desktops. The website feel comes
            // from seeing several crops at a glance instead of scrolling
            // a single column.
            LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final cols = w >= 1200
                    ? 4
                    : w >= 900
                        ? 3
                        : w >= 600
                            ? 2
                            : 1;
                const gap = 14.0;
                final cardWidth = (w - gap * (cols - 1)) / cols;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final c in filtered)
                      SizedBox(
                        width: cardWidth,
                        child: _MarketTile(
                          cropId: c.id,
                          cropName: c.cropName,
                          variety: c.variety,
                          quantityKg: c.quantityKg,
                          price: c.buyerPricePerKg,
                          location: c.location,
                          marketPrice: c.marketPrice,
                          imageUrl: c.imageUrl,
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _SortDropdown extends StatelessWidget {
  const _SortDropdown({required this.value, required this.onChanged});
  final _SortOption value;
  final ValueChanged<_SortOption> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_SortOption>(
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final opt in _SortOption.values)
          PopupMenuItem(
            value: opt,
            child: Row(
              children: [
                Icon(
                  opt == value
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 18,
                  color: opt == value
                      ? AppColors.accent
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(opt.label),
              ],
            ),
          ),
      ],
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.sort,
                size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value.label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down,
                size: 20, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _IconToggleButton extends StatelessWidget {
  const _IconToggleButton({
    required this.icon,
    required this.active,
    required this.onTap,
  });
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: active ? AppColors.accent : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Icon(
          icon,
          color: active ? Colors.white : AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _ChipRowLabel extends StatelessWidget {
  const _ChipRowLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.textSecondary,
      ),
    );
  }
}

/// Chip styled to match `_FilterChip` in `buyer_orders_screen.dart`.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.accent : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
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
    required this.marketPrice,
    this.imageUrl,
  });

  final String cropId;
  final String cropName;
  final String variety;
  final double quantityKg;
  final double price;
  final String location;
  // Today's bazar mulyo (admin-stamped) — shown alongside the
  // farmer's listed price so the buyer can sanity-check the rate.
  // The internal "fair-price" calculation is intentionally NOT
  // surfaced here; that's the farmer's pricing tool.
  final double marketPrice;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return _HoverCard(
      onTap: () => context.push('/buyer/crop/$cropId'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cover photo — square, fills card width.
          AspectRatio(
            aspectRatio: 1.4,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          CropIconChip(cropName: cropName, size: 96),
                      errorWidget: (_, __, ___) =>
                          CropIconChip(cropName: cropName, size: 96),
                    )
                  : Container(
                      color: AppColors.accentBg,
                      alignment: Alignment.center,
                      child: CropIconChip(cropName: cropName, size: 96),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        cropName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '৳${Bn.d(price.round())}',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        variety,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '/${tr('কেজি', 'kg')}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.scale,
                        size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      Bn.kg(quantityKg),
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
                if (marketPrice > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accentBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${tr('বাজার দর', 'Market')}: ৳${Bn.d(marketPrice.round())}/${tr('কেজি', 'kg')}',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Card wrapper that lifts on hover (web only) and triggers `onTap` on
/// click. Reusable across grid tiles and dashboards.
class _HoverCard extends StatefulWidget {
  const _HoverCard({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;

  @override
  State<_HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<_HoverCard> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hover ? AppColors.accentLight : AppColors.border,
            ),
            boxShadow: _hover
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
