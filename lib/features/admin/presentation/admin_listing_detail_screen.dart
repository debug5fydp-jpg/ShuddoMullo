import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../data/models/crop.dart';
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
            body: Center(child: Text(tr('লিস্টিং পাওয়া যায়নি', 'Listing not found'))),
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
                  child: CachedNetworkImage(
                    imageUrl: crop.imageUrl!,
                    height: 200,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      height: 200,
                      color: AppColors.border,
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(),
                    ),
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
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
                  _KV(
                    label: tr('ফোন', 'Phone'),
                    value: farmer?.phone ?? '—',
                  ),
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
                    label: tr('তালিকাভুক্ত দর', 'Listed price'),
                    value: '৳${Bn.d(crop.listedPricePerKg.round())}/${tr('কেজি', 'kg')}',
                    accent: AppColors.accent,
                  ),
                  _KV(
                    label: tr('ShuddhoMullo ন্যায্য দর', 'ShuddhoMullo fair price'),
                    value: Bn.priceRange(
                        crop.fairPriceLow, crop.fairPriceHigh),
                  ),
                  _KV(
                    label: tr('বাজার মূল্য', 'Market price'),
                    value: crop.marketPrice > 0
                        ? '৳${Bn.d(crop.marketPrice.round())}/${tr('কেজি', 'kg')}'
                        : '—',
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
              const SizedBox(height: 20),

              // Actions
              if (crop.status != CropStatus.sold)
                OutlinedButton.icon(
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(tr('বিক্রি হিসেবে চিহ্নিত করুন', 'Mark as sold')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    side: const BorderSide(color: AppColors.accent),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () async {
                    final ok = await _confirm(
                      context,
                      title: tr('নিশ্চিত?', 'Are you sure?'),
                      message: tr(
                          'এই লিস্টিংটি "বিক্রি হয়েছে" হিসেবে চিহ্নিত করা হবে।',
                          'This listing will be marked as "sold".'),
                      confirmLabel: tr('চিহ্নিত করুন', 'Mark'),
                    );
                    if (!ok) return;
                    await ref
                        .read(cropRepositoryProvider)
                        .markSold(crop.id);
                    ref.invalidate(adminCropProvider(cropId));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(tr('লিস্টিং বিক্রি হিসেবে চিহ্নিত হয়েছে', 'Listing marked as sold')),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: Text(tr('মুছে ফেলুন', 'Delete')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () async {
                  final ok = await _confirm(
                    context,
                    title: tr('লিস্টিং মুছবেন?', 'Delete listing?'),
                    message: tr(
                        'এই ক্রিয়াটি আর ফিরিয়ে আনা যাবে না। নিশ্চিত?',
                        'This action cannot be undone. Are you sure?'),
                    confirmLabel: tr('মুছে ফেলুন', 'Delete'),
                    confirmColor: AppColors.error,
                  );
                  if (!ok) return;
                  await ref.read(cropRepositoryProvider).delete(crop.id);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(tr('লিস্টিং মুছে ফেলা হয়েছে', 'Listing deleted')),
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
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
