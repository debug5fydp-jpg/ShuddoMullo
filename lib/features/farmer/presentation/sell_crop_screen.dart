import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_scaffold.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final crops = ref.read(farmerCropsProvider).valueOrNull ?? const [];
      final crop = crops.where((c) => c.id == widget.cropId).firstOrNull;
      if (crop == null) return;
      _quantity.text = crop.expectedYieldKg.round().toString();
      final mid = (crop.fairPriceLow + crop.fairPriceHigh) / 2;
      _price.text = (mid > 0 ? mid : crop.costPerKg * 1.2).round().toString();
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
    setState(() => _saving = true);
    try {
      final crops = ref.read(farmerCropsProvider).valueOrNull ?? const [];
      final crop = crops.where((c) => c.id == widget.cropId).firstOrNull;
      if (crop == null) return;
      final updated = crop.copyWith(
        quantityKg: double.parse(_quantity.text.trim()),
        listedPricePerKg: double.parse(_price.text.trim()),
      );
      await ref.read(cropRepositoryProvider).update(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('মার্কেটপ্লেসে প্রকাশিত হয়েছে')),
      );
      context.go('/farmer/orders');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'মার্কেটপ্লেসে বিক্রি',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'ফসলের পরিমাণ ও বিক্রয় মূল্য নিশ্চিত করুন। বিক্রয় তালিকায় প্রকাশের পর মধ্যস্থতাকারীরা অফার পাঠাবে।',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _quantity,
              decoration: const InputDecoration(
                labelText: S.quantity,
                suffixText: 'কেজি',
                prefixIcon: Icon(Icons.scale),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: V.positiveNum,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _price,
              decoration: const InputDecoration(
                labelText: 'বিক্রয় মূল্য (প্রতি কেজি)',
                suffixText: 'টাকা',
                prefixIcon: SizedBox(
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
                      'প্রত্যাশিত মোট মূল্য: ${Bn.taka(_estimate())}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Text(S.sellNow),
            ),
          ],
        ),
      ),
    );
  }

  double _estimate() {
    final q = double.tryParse(_quantity.text.trim()) ?? 0;
    final p = double.tryParse(_price.text.trim()) ?? 0;
    return q * p;
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
