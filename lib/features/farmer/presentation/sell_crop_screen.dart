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
      final updated = crop.copyWith(
        quantityKg: Bn.parseDouble(_quantity.text)!,
        listedPricePerKg: Bn.parseDouble(_price.text)!,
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
                labelText: tr('বিক্রয় মূল্য (প্রতি কেজি)', 'Sale price (per kg)'),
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
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.accentBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.tips_and_updates_outlined,
                      color: AppColors.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr(
                        'প্রত্যাশিত মোট মূল্য: ${Bn.taka(_estimate())}',
                        'Expected total: ${Bn.taka(_estimate())}',
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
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

  double _estimate() {
    final q = Bn.parseDouble(_quantity.text) ?? 0;
    final p = Bn.parseDouble(_price.text) ?? 0;
    return q * p;
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
