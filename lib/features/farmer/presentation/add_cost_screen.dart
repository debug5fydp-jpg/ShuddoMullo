import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/locale_digit_formatter.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../data/models/crop.dart';
import '../../../data/services/providers.dart';
import '../providers/farmer_providers.dart';

/// Cost-entry form. Saving runs the fair-price engine and persists both the
/// cost record and a price-calculation snapshot (see CropRepository). The
/// market-price reference now comes from the admin — if the crop doc has
/// `marketPrice == 0` (admin hasn't set it yet), the form is replaced by
/// a waiting card so the farmer can't compute a fair price against a zero.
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
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    for (final c in [_seed, _fert, _labor, _transport, _other]) {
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
    super.dispose();
  }

  double _parse(TextEditingController c) =>
      Bn.parseDouble(c.text) ?? 0;

  double get _total =>
      _parse(_seed) +
      _parse(_fert) +
      _parse(_labor) +
      _parse(_transport) +
      _parse(_other);

  Future<void> _save(Crop crop) async {
    if (!_formKey.currentState!.validate()) return;

    // Cost fields allow empty / 0, but at least one component must be
    // positive otherwise the fair-price engine has nothing to work with.
    if (_total <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('অন্তত একটি খরচ লিখুন', 'Enter at least one cost'))),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      // Market price comes from the admin-set crop.marketPrice — repo
      // reads that off the crop we pass in.
      final result = await ref.read(cropRepositoryProvider).addCostAndRecompute(
            crop: crop,
            seed: _parse(_seed),
            fertilizer: _parse(_fert),
            labor: _parse(_labor),
            transport: _parse(_transport),
            other: _parse(_other),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'ন্যায্য মূল্য: ${Bn.d(result.fairPriceLow.round())}-${Bn.d(result.fairPriceHigh.round())} টাকা/কেজি',
              'Fair price: ${Bn.d(result.fairPriceLow.round())}-${Bn.d(result.fairPriceHigh.round())} Tk/kg',
            ),
          ),
        ),
      );
      context.pushReplacement('/farmer/price?cropId=${crop.id}');
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('ত্রুটি: $e', 'Error: $e'))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Resolves the crop from the live farmer stream first, falling back to
  /// a one-shot fetch for deep-links / cold-start.
  Future<Crop?> _resolveCrop() async {
    final crops = ref.read(farmerCropsProvider).valueOrNull ?? const <Crop>[];
    final cached = crops.where((c) => c.id == widget.cropId).firstOrNull;
    if (cached != null) return cached;
    return ref.read(cropRepositoryProvider).fetch(widget.cropId);
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild whenever the stream ticks so the gate flips open the moment
    // admin stamps a price.
    final crops = ref.watch(farmerCropsProvider).valueOrNull ?? const <Crop>[];
    final cached = crops.where((c) => c.id == widget.cropId).firstOrNull;

    return AppScaffold(
      title: S.addCost,
      child: cached != null
          ? _buildBody(cached)
          : FutureBuilder<Crop?>(
              future: _resolveCrop(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final crop = snap.data;
                if (crop == null) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr('ফসল খুঁজে পাওয়া যায়নি', 'Crop not found'),
                      style: const TextStyle(color: AppColors.error),
                    ),
                  );
                }
                return _buildBody(crop);
              },
            ),
    );
  }

  Widget _buildBody(Crop crop) {
    if (crop.marketPrice <= 0) {
      return _WaitingForMarketPriceCard(cropName: crop.cropName);
    }
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TodaysMarketHeader(marketPrice: crop.marketPrice),
          const SizedBox(height: 14),
          _field(_seed, S.seedCost, Icons.agriculture,
              validator: V.nonNegativeNum),
          _field(_fert, S.fertilizerCost, Icons.local_florist_outlined,
              validator: V.nonNegativeNum),
          _field(_labor, S.laborCost, Icons.people_outline,
              validator: V.nonNegativeNum),
          _field(_transport, S.transportCost, Icons.local_shipping_outlined,
              validator: V.nonNegativeNum),
          _field(_other, S.otherCost, Icons.more_horiz,
              validator: V.nonNegativeNum),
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
                Expanded(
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
          OrganicButton(
            label: tr('সংরক্ষণ করুন ও ন্যায্য মূল্য দেখুন',
                'Save & show fair price'),
            icon: Icons.show_chart,
            size: OrganicButtonSize.large,
            fullWidth: true,
            loading: _saving,
            onPressed: () => _save(crop),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label,
    IconData icon, {
    required String? Function(String?) validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: LocaleDigitFormatter.list,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixText: tr('টাকা', 'Tk'),
        ),
        validator: validator,
      ),
    );
  }
}

/// Read-only header telling the farmer what market rate the fair-price
/// calc will compare their cost against. Updates reactively as the crop
/// doc's marketPrice changes (admin re-edits it).
class _TodaysMarketHeader extends StatelessWidget {
  const _TodaysMarketHeader({required this.marketPrice});
  final double marketPrice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accentLight),
      ),
      child: Row(
        children: [
          const Icon(Icons.storefront_outlined, color: AppColors.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('আজকের বাজার মূল্য', "Today's market price"),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '৳${Bn.d(marketPrice.round())}/${tr('কেজি', 'kg')}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown in place of the cost form when the admin hasn't set today's
/// market price yet. Explains the hand-off so the farmer knows why they
/// can't proceed, and matches the VerificationRequiredBanner orange
/// palette for consistency.
class _WaitingForMarketPriceCard extends StatelessWidget {
  const _WaitingForMarketPriceCard({required this.cropName});
  final String cropName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hourglass_empty, color: Colors.orange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('বাজার মূল্যের অপেক্ষায়', 'Waiting for market price'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tr(
              '"$cropName" এর জন্য অ্যাডমিন এখনো আজকের বাজার মূল্য সেট করেননি। সেট হওয়ার পর আপনি খরচ যোগ করতে পারবেন এবং ন্যায্য মূল্য হিসাব করা হবে।',
              'An admin has not yet set today\'s market price for "$cropName". Once set you will be able to add costs and the fair price will be calculated.',
            ),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
