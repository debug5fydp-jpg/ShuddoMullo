import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/utils/locale_digit_formatter.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../core/widgets/verification_required_banner.dart';
import '../../../data/models/crop.dart';
import '../../../data/services/pricing_service.dart';
import '../../../data/services/providers.dart';
import '../providers/farmer_providers.dart';

/// Simple "list crop on marketplace" form. Confirms the quantity + listed
/// price (defaults to the fair-price midpoint) then flips the crop status
/// to active so buyers can browse it.
class SellCropScreen extends ConsumerStatefulWidget {
  const SellCropScreen({super.key, required this.cropId});
  final String cropId;

  @override
  ConsumerState<SellCropScreen> createState() => _SellCropScreenState();
}

class _SellCropScreenState extends ConsumerState<SellCropScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _price = TextEditingController();
  bool _saving = false;
  // Margin used for the live preview — seeded from the resolved
  // crop in initState, may diverge if admin updates the listing
  // mid-form.
  double _marginPercent = PricingService.kDefaultPlatformMarginPercent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Re-render the buyer-price panel whenever the user types.
    _price.removeListener(_repaint);
    _price.addListener(_repaint);
    _quantity.removeListener(_repaint);
    _quantity.addListener(_repaint);
  }

  void _repaint() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Prefer the already-streamed crop, fall back to a one-shot fetch
      // when this screen was reached via deep link or cold start before
      // the farmer stream has emitted.
      final crops = ref.read(farmerCropsProvider).valueOrNull ?? const [];
      var crop = crops.where((c) => c.id == widget.cropId).firstOrNull;
      crop ??= await ref.read(cropRepositoryProvider).fetch(widget.cropId);
      if (!mounted || crop == null) return;
      String numLocalised(num n) {
        final s = n.round().toString();
        return AppLocale.current == AppLocale.bn ? Bn.d(s) : s;
      }
      _quantity.text = numLocalised(crop.expectedYieldKg);
      final mid = (crop.fairPriceLow + crop.fairPriceHigh) / 2;
      _price.text = numLocalised(mid > 0 ? mid : crop.costPerKg * 1.2);
      // Pull the LIVE global margin instead of trusting the
      // crop's snapshot — admin may have just updated it, and
      // batch propagation hasn't reached this draft yet. Falls
      // back to the crop's own value if the global read fails.
      try {
        _marginPercent = await ref
            .read(platformConfigRepositoryProvider)
            .fetchPlatformMargin();
      } on Object {
        _marginPercent = crop.platformMarginPercent;
      }
      setState(() {}); // repaint the estimate panel with the seeded values
    });
  }

  @override
  void dispose() {
    _quantity.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!isFullyVerified(ref.read(currentUserProvider).valueOrNull)) return;

    // Resolve the crop via stream first, then fall back to Firestore.
    final crops = ref.read(farmerCropsProvider).valueOrNull ?? const [];
    var crop = crops.where((c) => c.id == widget.cropId).firstOrNull;
    crop ??= await ref.read(cropRepositoryProvider).fetch(widget.cropId);
    if (crop == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('ফসল খুঁজে পাওয়া যায়নি', 'Crop not found'))),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      // Snapshot the live global margin into the crop on publish so
      // buyer + order math uses what admin has set today, not what
      // the doc had when it was first drafted.
      final liveMargin = await ref
          .read(platformConfigRepositoryProvider)
          .fetchPlatformMargin();
      final updated = crop.copyWith(
        quantityKg: Bn.parseDouble(_quantity.text)!,
        listedPricePerKg: Bn.parseDouble(_price.text)!,
        platformMarginPercent: liveMargin,
        status: CropStatus.active,
      );
      await ref.read(cropRepositoryProvider).update(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('মার্কেটপ্লেসে প্রকাশিত হয়েছে', 'Listed on marketplace'))),
      );
      context.pushReplacement('/farmer/orders');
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
    final verified =
        isFullyVerified(ref.watch(currentUserProvider).valueOrNull);
    return AppScaffold(
      title: tr('মার্কেটপ্লেসে বিক্রি', 'Sell on marketplace'),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VerificationRequiredBanner(),
            Text(
              tr(
                'ফসলের পরিমাণ ও বিক্রয় মূল্য নিশ্চিত করুন। বিক্রয় তালিকায় প্রকাশের পর ব্যবসায়ীরা অফার পাঠাবে।',
                'Confirm the quantity and sale price. Once listed, traders will send offers.',
              ),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _quantity,
              decoration: InputDecoration(
                labelText: S.quantity,
                suffixText: tr('কেজি', 'kg'),
                prefixIcon: const Icon(Icons.scale),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: LocaleDigitFormatter.list,
              validator: V.positiveNum,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _price,
              decoration: InputDecoration(
                labelText: tr('আপনার প্রত্যাশিত মূল্য (প্রতি কেজি)',
                    'Your expected price (per kg)'),
                helperText: tr(
                  'এটিই আপনি প্রতি কেজিতে পাবেন। প্ল্যাটফর্ম ফি ক্রেতার ওপর যোগ করা হবে।',
                  "This is what you'll receive per kg. The platform fee is added on top for the buyer.",
                ),
                suffixText: tr('টাকা', 'Tk'),
                prefixIcon: const SizedBox(
                  width: 48,
                  child: Center(
                    child: Text(
                      '৳',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: LocaleDigitFormatter.list,
              validator: V.positiveNum,
            ),
            const SizedBox(height: 16),
            _PriceBreakdownPanel(
              farmerPricePerKg: Bn.parseDouble(_price.text) ?? 0,
              quantityKg: Bn.parseDouble(_quantity.text) ?? 0,
              marginPercent: _marginPercent,
            ),
            const SizedBox(height: 16),
            OrganicButton(
              label: S.sellNow,
              icon: Icons.storefront,
              size: OrganicButtonSize.large,
              fullWidth: true,
              loading: _saving,
              onPressed: verified ? _submit : null,
            ),
          ],
        ),
      ),
    );
  }

}

/// Live preview of the three-line settlement: what the buyer pays,
/// what the farmer earns, and the platform's cut. Updates on every
/// keystroke in the price/quantity fields above. Shrinks to a
/// "enter values to see your earnings" empty state when the inputs
/// are blank or zero.
class _PriceBreakdownPanel extends StatelessWidget {
  const _PriceBreakdownPanel({
    required this.farmerPricePerKg,
    required this.quantityKg,
    required this.marginPercent,
  });

  final double farmerPricePerKg;
  final double quantityKg;
  final double marginPercent;

  @override
  Widget build(BuildContext context) {
    final hasInput = farmerPricePerKg > 0 && quantityKg > 0;
    final buyerPricePerKg =
        PricingService.buyerPrice(farmerPricePerKg, marginPercent);
    final platformPerKg =
        PricingService.marginPerKg(farmerPricePerKg, marginPercent);
    final farmerTotal = farmerPricePerKg * quantityKg;
    final buyerTotal = buyerPricePerKg * quantityKg;
    final platformTotal = platformPerKg * quantityKg;
    final marginLabel = Bn.d(marginPercent.toStringAsFixed(0));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accentLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_long_outlined,
                  color: AppColors.accent),
              const SizedBox(width: 8),
              Text(
                tr('মূল্য বিভাজন', 'Price breakdown'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          if (!hasInput) ...[
            const SizedBox(height: 10),
            Text(
              tr(
                'মূল্য ও পরিমাণ লিখুন — উপার্জন এখানে দেখানো হবে।',
                "Enter price and quantity — your earnings will appear here.",
              ),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            _BreakdownRow(
              label: tr('ক্রেতা প্রদান করবেন', 'Buyer pays'),
              perKg: buyerPricePerKg,
              total: buyerTotal,
              accent: AppColors.textPrimary,
            ),
            const SizedBox(height: 6),
            _BreakdownRow(
              label: tr(
                'প্ল্যাটফর্ম ফি ($marginLabel%)',
                'Platform fee ($marginLabel%)',
              ),
              perKg: platformPerKg,
              total: platformTotal,
              accent: AppColors.textSecondary,
            ),
            const Divider(height: 18),
            _BreakdownRow(
              label: tr('আপনি পাবেন', 'You receive'),
              perKg: farmerPricePerKg,
              total: farmerTotal,
              accent: AppColors.accent,
              bold: true,
            ),
          ],
        ],
      ),
    );
  }
}

/// Formats a per-kg taka value: drops the decimal when it's a whole
/// number, keeps two digits otherwise. This way "19" stays "19" but
/// a 3% slice on 19 reads as "0.57" instead of being rounded up to a
/// misleading "1" (which would inflate the apparent margin to ~5%).
String _formatPerKg(double v) {
  final rounded = (v * 100).roundToDouble() / 100;
  if (rounded == rounded.roundToDouble()) {
    return rounded.toStringAsFixed(0);
  }
  return rounded.toStringAsFixed(2);
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.perKg,
    required this.total,
    required this.accent,
    this.bold = false,
  });

  final String label;
  final double perKg;
  final double total;
  final Color accent;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final weight = bold ? FontWeight.w900 : FontWeight.w700;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Text(
            label,
            style: TextStyle(
              color: bold ? AppColors.textPrimary : AppColors.textSecondary,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Text(
            '৳${Bn.d(_formatPerKg(perKg))}/${tr('কেজি', 'kg')}',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: accent,
              fontWeight: weight,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 4,
          child: Text(
            Bn.taka(total),
            textAlign: TextAlign.right,
            style: TextStyle(
              color: accent,
              fontWeight: weight,
              fontSize: bold ? 16 : 14,
            ),
          ),
        ),
      ],
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
