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

/// Cost-entry form. Saving runs the fair-price engine and persists both the
/// cost record and a price-calculation snapshot (see CropRepository). A
/// running total of "মোট খরচ" is shown live as the farmer types.
class AddCostScreen extends ConsumerStatefulWidget {
  const AddCostScreen({super.key, required this.cropId});

  final String cropId;

  @override
  ConsumerState<AddCostScreen> createState() => _AddCostScreenState();
}

class _AddCostScreenState extends ConsumerState<AddCostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _seed = TextEditingController();
  final _fert = TextEditingController();
  final _labor = TextEditingController();
  final _transport = TextEditingController();
  final _other = TextEditingController();
  final _market = TextEditingController(text: '28'); // default ref market price
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    for (final c in [_seed, _fert, _labor, _transport, _other, _market]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _seed.dispose();
    _fert.dispose();
    _labor.dispose();
    _transport.dispose();
    _other.dispose();
    _market.dispose();
    super.dispose();
  }

  double _parse(TextEditingController c) =>
      double.tryParse(c.text.trim()) ?? 0;

  double get _total =>
      _parse(_seed) +
      _parse(_fert) +
      _parse(_labor) +
      _parse(_transport) +
      _parse(_other);

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final crops = ref.read(farmerCropsProvider).valueOrNull ?? const [];
    final crop = crops.where((c) => c.id == widget.cropId).firstOrNull;
    if (crop == null) return;
    setState(() => _saving = true);
    try {
      final result = await ref.read(cropRepositoryProvider).addCostAndRecompute(
            crop: crop,
            seed: _parse(_seed),
            fertilizer: _parse(_fert),
            labor: _parse(_labor),
            transport: _parse(_transport),
            other: _parse(_other),
            marketPrice: _parse(_market),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'ন্যায্য মূল্য: ${Bn.d(result.fairPriceLow.round())}-${Bn.d(result.fairPriceHigh.round())} টাকা/কেজি',
          ),
        ),
      );
      context.go('/farmer/price?cropId=${crop.id}');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: S.addCost,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(_seed, S.seedCost, Icons.agriculture),
            _field(_fert, S.fertilizerCost, Icons.local_florist_outlined),
            _field(_labor, S.laborCost, Icons.people_outline),
            _field(_transport, S.transportCost, Icons.local_shipping_outlined),
            _field(_other, S.otherCost, Icons.more_horiz),
            const Divider(height: 32),
            _field(_market, S.marketPrice, Icons.storefront_outlined),
            const SizedBox(height: 16),
            // Live total — updates as the farmer types. Big green card so the
            // supervisor can see the cost calc in real time during demo.
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accentBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.accentLight),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      S.totalCost,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    Bn.taka(_total),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accentLight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('সংরক্ষণ করুন ও ন্যায্য মূল্য দেখুন'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixText: 'টাকা',
        ),
        validator: V.positiveNum,
      ),
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
