import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
            child: const Text('বাতিল'),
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
        appBar: AppBar(title: const Text('লিস্টিং')),
        body: Center(child: Text('ত্রুটি: $e')),
      ),
      data: (crop) {
        if (crop == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(title: const Text('লিস্টিং')),
            body: const Center(child: Text('লিস্টিং পাওয়া যায়নি')),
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
                title: 'কৃষক',
                children: [
                  _KV(
                    label: 'নাম',
                    value: farmer?.name ?? '— লোড হচ্ছে —',
                  ),
                  _KV(
                    label: 'ফোন',
                    value: farmer?.phone ?? '—',
                  ),
                  _KV(
                    label: 'গ্রাম / ইউনিয়ন',
                    value: farmer == null
                        ? '—'
                        : '${farmer.village} / ${farmer.union}',
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Listing details
              _SectionCard(
                title: 'লিস্টিং',
                children: [
                  _KV(
                    label: 'পরিমাণ',
                    value: Bn.kg(crop.quantityKg),
                  ),
                  _KV(
                    label: 'তালিকাভুক্ত দর',
                    value: '৳${Bn.d(crop.listedPricePerKg.round())}/কেজি',
                    accent: AppColors.accent,
                  ),
                  _KV(
                    label: 'ShuddhoMullo ন্যায্য দর',
                    value: Bn.priceRange(
                        crop.fairPriceLow, crop.fairPriceHigh),
                  ),
                  _KV(
                    label: 'বাজার মূল্য',
                    value: crop.marketPrice > 0
                        ? '৳${Bn.d(crop.marketPrice.round())}/কেজি'
                        : '—',
                  ),
                  _KV(
                    label: 'খরচ/কেজি',
                    value: crop.costPerKg > 0
                        ? '৳${Bn.d(crop.costPerKg.round())}'
                        : '—',
                  ),
                  _KV(
                    label: 'তৈরি হয়েছে',
                    value: formatDateBn(crop.createdAt),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Actions
              if (crop.status != CropStatus.sold)
                OutlinedButton.icon(
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('বিক্রি হিসেবে চিহ্নিত করুন'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    side: const BorderSide(color: AppColors.accent),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () async {
                    final ok = await _confirm(
                      context,
                      title: 'নিশ্চিত?',
                      message:
                          'এই লিস্টিংটি "বিক্রি হয়েছে" হিসেবে চিহ্নিত করা হবে।',
                      confirmLabel: 'চিহ্নিত করুন',
                    );
                    if (!ok) return;
                    await ref
                        .read(cropRepositoryProvider)
                        .markSold(crop.id);
                    ref.invalidate(adminCropProvider(cropId));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('লিস্টিং বিক্রি হিসেবে চিহ্নিত হয়েছে'),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: const Text('মুছে ফেলুন'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () async {
                  final ok = await _confirm(
                    context,
                    title: 'লিস্টিং মুছবেন?',
                    message:
                        'এই ক্রিয়াটি আর ফিরিয়ে আনা যাবে না। নিশ্চিত?',
                    confirmLabel: 'মুছে ফেলুন',
                    confirmColor: AppColors.error,
                  );
                  if (!ok) return;
                  await ref.read(cropRepositoryProvider).delete(crop.id);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('লিস্টিং মুছে ফেলা হয়েছে'),
                    ),
                  );
                  context.go('/admin/listings');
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
          'সক্রিয়',
          AppColors.statusCompleted,
          AppColors.statusCompletedBg,
        ),
      CropStatus.draft => (
          'ড্রাফট',
          AppColors.statusPending,
          AppColors.statusPendingBg,
        ),
      CropStatus.sold => (
          'বিক্রীত',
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
