import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/locale_digit_formatter.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../data/models/crop.dart';
import '../../../data/models/notification_item.dart';
import '../../../data/services/pricing_service.dart';
import '../../../data/services/providers.dart';
import '../providers/admin_providers.dart';

/// Admin inspection screen for a single crop listing. Reached from
/// `/admin/listings/:cropId`. Provides the two moderation actions
/// (delete + mark-sold), both confirmed via AlertDialog.
class AdminListingDetailScreen extends ConsumerWidget {
  const AdminListingDetailScreen({super.key, required this.cropId});
  final String cropId;

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    Color? confirmColor,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('বাতিল', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: confirmColor ?? AppColors.accent,
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cropAsync = ref.watch(adminCropProvider(cropId));

    return cropAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: Text(tr('লিস্টিং', 'Listing'))),
        body: Center(child: Text(tr('ত্রুটি: $e', 'Error: $e'))),
      ),
      data: (crop) {
        if (crop == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(title: Text(tr('লিস্টিং', 'Listing'))),
            body: Center(
              child: Text(tr('লিস্টিং পাওয়া যায়নি', 'Listing not found')),
            ),
          );
        }

        // Farmer profile needed for name/phone display — one-shot fetch via
        // the same admin provider.
        final farmerAsync = ref.watch(adminUserProvider(crop.farmerId));
        final farmer = farmerAsync.valueOrNull;

        return AppScaffold(
          title: crop.cropName,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (crop.imageUrl != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 200,
                    color: AppColors.accentBg,
                    child: CachedNetworkImage(
                      imageUrl: crop.imageUrl!,
                      fit: BoxFit.contain,
                      placeholder: (_, __) => Container(
                        color: AppColors.border,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(),
                      ),
                      errorWidget: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Header — crop name + variety + location
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.accentBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    CropIconChip(cropName: crop.cropName, size: 56),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            crop.cropName,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            crop.variety,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.location_on, size: 14),
                              const SizedBox(width: 4),
                              Text(crop.location),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _StatusBadge(status: crop.status),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Farmer info
              _SectionCard(
                title: tr('কৃষক', 'Farmer'),
                children: [
                  _KV(
                    label: tr('নাম', 'Name'),
                    value: farmer?.name ?? tr('— লোড হচ্ছে —', '— loading —'),
                  ),
                  _KV(label: tr('ফোন', 'Phone'), value: farmer?.phone ?? '—'),
                  _KV(
                    label: tr('গ্রাম / ইউনিয়ন', 'Village / Union'),
                    value: farmer == null
                        ? '—'
                        : '${farmer.village} / ${farmer.union}',
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Listing details
              _SectionCard(
                title: tr('লিস্টিং', 'Listing'),
                children: [
                  _KV(
                    label: tr('পরিমাণ', 'Quantity'),
                    value: Bn.kg(crop.quantityKg),
                  ),
                  _KV(
                    label: tr('কৃষকের প্রত্যাশিত দর', "Farmer's price"),
                    value:
                        '৳${Bn.d(crop.listedPricePerKg.round())}/${tr('কেজি', 'kg')}',
                  ),
                  _KV(
                    label: tr(
                      'প্ল্যাটফর্ম মার্জিন',
                      'Platform margin',
                    ),
                    value:
                        '${Bn.d(crop.platformMarginPercent.toStringAsFixed(0))}% '
                        '(৳${Bn.d(crop.platformMarginPerKg.round())}/${tr('কেজি', 'kg')})',
                  ),
                  _KV(
                    label: tr('ক্রেতার দর', 'Buyer price'),
                    value:
                        '৳${Bn.d(crop.buyerPricePerKg.round())}/${tr('কেজি', 'kg')}',
                    accent: AppColors.accent,
                  ),
                  _KV(
                    label: tr(
                      'ShuddhoMullo ন্যায্য দর',
                      'ShuddhoMullo fair price',
                    ),
                    value: Bn.priceRange(crop.fairPriceLow, crop.fairPriceHigh),
                  ),
                  _KV(
                    label: tr('খরচ/কেজি', 'Cost/kg'),
                    value: crop.costPerKg > 0
                        ? '৳${Bn.d(crop.costPerKg.round())}'
                        : '—',
                  ),
                  _KV(
                    label: tr('তৈরি হয়েছে', 'Created'),
                    value: formatDateBn(crop.createdAt),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Per-listing margin override — admin can dial the
              // platform's cut up or down for this specific crop.
              _MarginEditorCard(
                key: ValueKey(
                    'margin-${crop.id}-${crop.platformMarginPercent}'),
                crop: crop,
              ),
              const SizedBox(height: 12),

              // Market-price editor — admin stamps today's bajar mulyo
              // here and the farmer gets pinged to add their cost
              // breakdown. Key on crop.id + crop.marketPrice so the
              // controller resets when admin provider reloads with new
              // data.
              _MarketPriceCard(
                key: ValueKey('mp-${crop.id}-${crop.marketPrice}'),
                crop: crop,
              ),
              const SizedBox(height: 20),

              // Actions
              if (crop.status != CropStatus.sold)
                OrganicButton(
                  icon: Icons.check_circle_outline,
                  label: tr('বিক্রি হিসেবে চিহ্নিত করুন', 'Mark as sold'),
                  size: OrganicButtonSize.large,
                  fullWidth: true,
                  onPressed: () async {
                    final ok = await _confirm(
                      context,
                      title: tr('নিশ্চিত?', 'Are you sure?'),
                      message: tr(
                        'এই লিস্টিংটি "বিক্রি হয়েছে" হিসেবে চিহ্নিত করা হবে।',
                        'This listing will be marked as "sold".',
                      ),
                      confirmLabel: tr('চিহ্নিত করুন', 'Mark'),
                    );
                    if (!ok) return;
                    await ref.read(cropRepositoryProvider).markSold(crop.id);
                    ref.invalidate(adminCropProvider(cropId));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          tr(
                            'লিস্টিং বিক্রি হিসেবে চিহ্নিত হয়েছে',
                            'Listing marked as sold',
                          ),
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 10),
              OrganicButton(
                icon: Icons.delete_outline,
                label: tr('মুছে ফেলুন', 'Delete'),
                variant: OrganicButtonVariant.destructive,
                size: OrganicButtonSize.large,
                fullWidth: true,
                onPressed: () async {
                  final ok = await _confirm(
                    context,
                    title: tr('লিস্টিং মুছবেন?', 'Delete listing?'),
                    message: tr(
                      'এই ক্রিয়াটি আর ফিরিয়ে আনা যাবে না। নিশ্চিত?',
                      'This action cannot be undone. Are you sure?',
                    ),
                    confirmLabel: tr('মুছে ফেলুন', 'Delete'),
                    confirmColor: AppColors.error,
                  );
                  if (!ok) return;
                  await ref.read(cropRepositoryProvider).delete(crop.id);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        tr('লিস্টিং মুছে ফেলা হয়েছে', 'Listing deleted'),
                      ),
                    ),
                  );
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/admin/listings');
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Small helpers ──────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});
  final String title;
  final List<Widget> children;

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
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _KV extends StatelessWidget {
  const _KV({required this.label, required this.value, this.accent});
  final String label;
  final String value;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: accent ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final CropStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (status) {
      CropStatus.active => (
        tr('সক্রিয়', 'Active'),
        AppColors.statusCompleted,
        AppColors.statusCompletedBg,
      ),
      CropStatus.draft => (
        tr('ড্রাফট', 'Draft'),
        AppColors.statusPending,
        AppColors.statusPendingBg,
      ),
      CropStatus.sold => (
        tr('বিক্রীত', 'Sold'),
        AppColors.textSecondary,
        AppColors.border,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Editable "today's market price" card shown on the admin listing
/// detail screen. Submitting updates `crop.marketPrice` and notifies the
/// farmer that they can now enter their cost breakdown.
class _MarketPriceCard extends ConsumerStatefulWidget {
  const _MarketPriceCard({super.key, required this.crop});

  final Crop crop;

  @override
  ConsumerState<_MarketPriceCard> createState() => _MarketPriceCardState();
}

class _MarketPriceCardState extends ConsumerState<_MarketPriceCard> {
  late final TextEditingController _ctrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final raw = widget.crop.marketPrice > 0
        ? widget.crop.marketPrice.round().toString()
        : '';
    _ctrl = TextEditingController(
      text: AppLocale.current == AppLocale.bn ? Bn.d(raw) : raw,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = Bn.parseDouble(_ctrl.text);
    if (value == null || value <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('বৈধ বাজার মূল্য দিন', 'Enter a valid market price'),
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(cropRepositoryProvider)
          .setMarketPrice(widget.crop.id, value);

      // Ping the farmer so they can proceed to cost entry.
      try {
        await ref
            .read(notificationServiceProvider)
            .push(
              userId: widget.crop.farmerId,
              title: tr('বাজার মূল্য সেট হয়েছে', 'Market price set'),
              body: tr(
                '"${widget.crop.cropName}" এর আজকের বাজার মূল্য ৳${value.round()}/কেজি। এখন খরচ লিখুন।',
                'Today\'s market price for "${widget.crop.cropName}" is ৳${value.round()}/kg. You can now add costs.',
              ),
              type: AppNotificationType.priceAlert,
              route: '/farmer/add-cost?cropId=${widget.crop.id}',
            );
      } on Object catch (e) {
        debugPrint('[admin_listing] farmer notify failed: $e');
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('বাজার মূল্য সংরক্ষিত হয়েছে', 'Market price saved'),
          ),
        ),
      );
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('ত্রুটি: $e', 'Error: $e'))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPrice = widget.crop.marketPrice > 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accentLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_outlined, color: AppColors.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('আজকের বাজার মূল্য', "Today's market price"),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            hasPrice
                ? tr(
                    'এই দর কৃষকের ন্যায্য মূল্য হিসাবে ব্যবহৃত হবে।',
                    'This rate will be used for the farmer\'s fair-price calculation.',
                  )
                : tr(
                    'কৃষক "${widget.crop.cropName}" এর জন্য আজকের বাজার দর লিখুন। সেট করার পর কৃষক খরচ যোগ করতে পারবেন।',
                    'Enter today\'s market rate for "${widget.crop.cropName}". Once set, the farmer can add their costs.',
                  ),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: LocaleDigitFormatter.list,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              labelText: tr(
                'বাজার মূল্য (প্রতি কেজি)',
                'Market price (per kg)',
              ),
              suffixText: tr('টাকা', 'Tk'),
              prefixIcon: const Icon(Icons.attach_money),
            ),
          ),
          const SizedBox(height: 12),
          OrganicButton(
            label: hasPrice
                ? tr('মূল্য আপডেট করুন', 'Update price')
                : tr('মূল্য সংরক্ষণ করুন', 'Save price'),
            icon: Icons.save_outlined,
            size: OrganicButtonSize.large,
            fullWidth: true,
            loading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

/// Per-listing margin slider. Reads / writes `crop.platformMarginPercent`
/// via CropRepository.setPlatformMargin. Range is bounded by
/// [PricingService.kMinMarginPercent] / [kMaxMarginPercent]. Live
/// preview shows the buyer-facing price as the slider moves.
class _MarginEditorCard extends ConsumerStatefulWidget {
  const _MarginEditorCard({super.key, required this.crop});
  final Crop crop;

  @override
  ConsumerState<_MarginEditorCard> createState() => _MarginEditorCardState();
}

class _MarginEditorCardState extends ConsumerState<_MarginEditorCard> {
  late double _margin;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _margin = widget.crop.platformMarginPercent
        .clamp(PricingService.kMinMarginPercent,
            PricingService.kMaxMarginPercent);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(cropRepositoryProvider)
          .setPlatformMargin(widget.crop.id, _margin);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('মার্জিন আপডেট হয়েছে', 'Margin updated'))),
      );
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('ত্রুটি: $e', 'Error: $e'))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final farmerPrice = widget.crop.listedPricePerKg;
    final buyerPrice = PricingService.buyerPrice(farmerPrice, _margin);
    final perKgFee = PricingService.marginPerKg(farmerPrice, _margin);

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
              const Icon(Icons.tune, color: AppColors.accent),
              const SizedBox(width: 8),
              Text(
                tr('প্ল্যাটফর্ম মার্জিন', 'Platform margin'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${Bn.d(_margin.toStringAsFixed(0))}%',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          Slider(
            value: _margin,
            min: PricingService.kMinMarginPercent,
            max: PricingService.kMaxMarginPercent,
            divisions:
                (PricingService.kMaxMarginPercent).round(),
            activeColor: AppColors.accent,
            onChanged: _saving ? null : (v) => setState(() => _margin = v),
          ),
          if (farmerPrice > 0) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr('কৃষক পাবেন', 'Farmer earns'),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  '৳${Bn.d(farmerPrice.round())}/${tr('কেজি', 'kg')}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr('প্ল্যাটফর্ম ফি', 'Platform fee'),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  '৳${Bn.d(perKgFee.round())}/${tr('কেজি', 'kg')}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const Divider(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr('ক্রেতা প্রদান করবেন', 'Buyer pays'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
                Text(
                  '৳${Bn.d(buyerPrice.round())}/${tr('কেজি', 'kg')}',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ] else
            Text(
              tr(
                'কৃষক এখনো প্রত্যাশিত দর সেট করেননি — তিনি সেট করার পর প্রিভিউ দেখাবে।',
                "Farmer hasn't set their expected price yet — preview will appear once they do.",
              ),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          const SizedBox(height: 14),
          OrganicButton(
            label: tr('মার্জিন আপডেট করুন', 'Update margin'),
            icon: Icons.save_outlined,
            size: OrganicButtonSize.medium,
            fullWidth: true,
            loading: _saving,
            onPressed: _margin == widget.crop.platformMarginPercent
                ? null
                : _save,
          ),
        ],
      ),
    );
  }
}
