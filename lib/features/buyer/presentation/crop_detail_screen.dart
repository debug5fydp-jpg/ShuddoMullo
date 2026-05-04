import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/locale_digit_formatter.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/crop_icon.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../core/widgets/verification_required_banner.dart';
import '../../../data/models/order.dart';
import '../../../data/services/providers.dart';

/// Buyer's view of a single crop + "send purchase request" action. The
/// offered quantity/price are pre-populated from the listing so the buyer
/// only needs to confirm. Submitting creates a pending order and fires the
/// farmer-side notification via the order repository.
class CropDetailScreen extends ConsumerStatefulWidget {
  const CropDetailScreen({super.key, required this.cropId});
  final String cropId;

  @override
  ConsumerState<CropDetailScreen> createState() => _CropDetailScreenState();
}

class _CropDetailScreenState extends ConsumerState<CropDetailScreen> {
  final _qty = TextEditingController();
  final _price = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final me = ref.read(currentUserProvider).valueOrNull;
    if (me == null) return;
    if (!isFullyVerified(me)) return;
    setState(() => _sending = true);
    try {
      final crop = await ref.read(cropRepositoryProvider).fetch(widget.cropId);
      if (crop == null) return;

      final farmer = await ref
          .read(userRepositoryProvider)
          .fetch(crop.farmerId);

      // The buyer types the price they're willing to pay — that's
      // already buyer-side (margin baked in). Back-out the farmer's
      // earnings by reversing the listing's margin so the admin's
      // settlement amount stays correct even if the buyer counter-
      // offered below the listed price.
      final offeredPrice =
          Bn.parseDouble(_price.text) ?? crop.buyerPricePerKg;
      final marginMul = 1 + crop.platformMarginPercent / 100;
      final farmerPrice = marginMul <= 1
          ? offeredPrice
          : (offeredPrice / marginMul).roundToDouble();
      final order = PurchaseOrder(
        id: '',
        buyerId: me.uid,
        buyerName: me.name,
        farmerId: crop.farmerId,
        farmerName: farmer?.name ?? '',
        cropId: crop.id,
        cropName: crop.cropName,
        quantityKg: Bn.parseDouble(_qty.text) ?? crop.quantityKg,
        offeredPricePerKg: offeredPrice,
        farmerPricePerKg: farmerPrice,
        status: OrderStatus.pending,
        createdAt: DateTime.now(),
        farmerLocation: crop.location,
        buyerLocation: me.village,
        farmerPhone: farmer?.phone ?? '',
        buyerPhone: me.phone,
      );
      await ref.read(orderRepositoryProvider).create(order);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('অনুরোধ পাঠানো হয়েছে', 'Request sent'))),
      );
      context.push('/buyer/orders');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cropAsync = ref.watch(cropRepositoryProvider).fetch(widget.cropId);
    return FutureBuilder(
      future: cropAsync,
      builder: (context, snap) {
        final crop = snap.data;
        if (crop == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        // Seed defaults once.
        // Seed the form in the active locale's digit script so the
        // values look natural to a Bangla user.
        String numLocalised(num n) {
          final s = n.round().toString();
          return AppLocale.current == AppLocale.bn ? Bn.d(s) : s;
        }

        if (_qty.text.isEmpty) {
          _qty.text = numLocalised(crop.quantityKg);
        }
        if (_price.text.isEmpty) {
          // Seed with the buyer-facing price — the farmer's expected
          // price plus the platform margin. This is the single number
          // the buyer should see + transact against.
          _price.text = numLocalised(crop.buyerPricePerKg);
        }

        final verified = isFullyVerified(
          ref.watch(currentUserProvider).valueOrNull,
        );
        return AppScaffold(
          title: crop.cropName,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const VerificationRequiredBanner(),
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
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _Info(
                      label: tr('তালিকাভুক্ত পরিমাণ', 'Listed quantity'),
                      value: Bn.kg(crop.quantityKg),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Info(
                      label: tr('তালিকাভুক্ত দর', 'Listed price'),
                      value:
                          '৳${Bn.d(crop.buyerPricePerKg.round())}/${tr('কেজি', 'kg')}',
                      accent: AppColors.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                tr('অফার পাঠান', 'Send offer'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _qty,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: LocaleDigitFormatter.list,
                decoration: InputDecoration(
                  labelText: S.quantity,
                  suffixText: tr('কেজি', 'kg'),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: LocaleDigitFormatter.list,
                decoration: InputDecoration(
                  labelText: tr(
                    'প্রস্তাবিত দর (প্রতি কেজি)',
                    'Proposed price (per kg)',
                  ),
                  suffixText: tr('টাকা', 'BDT'),
                ),
              ),
              const SizedBox(height: 16),
              OrganicButton(
                label: tr('অফার পাঠান', 'Send offer'),
                icon: Icons.send,
                size: OrganicButtonSize.large,
                fullWidth: true,
                loading: _sending,
                onPressed: verified ? _send : null,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value, this.accent});
  final String label;
  final String value;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: accent ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
