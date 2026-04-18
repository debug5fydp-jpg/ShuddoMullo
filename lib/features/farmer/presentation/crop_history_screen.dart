import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/section_header.dart';
import '../../../data/models/cost_record.dart';
import '../../../data/models/crop.dart';
import '../../../data/models/price_calculation.dart';
import '../../../data/services/providers.dart';

/// Crop history: a chronological view of every cost record the farmer has
/// entered for a single crop, alongside the fair-price snapshots those
/// inputs produced. Two sections:
///   • Fair-price chart — low/high lines over time (fl_chart LineChart)
///   • Cost records list — newest-first cards with the five-way breakdown
///
/// The screen one-shot fetches the parent crop to show name/variety in the
/// AppBar + a small summary block (cost/kg, fair range, last market price).
class CropHistoryScreen extends ConsumerWidget {
  const CropHistoryScreen({super.key, required this.cropId});

  final String cropId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cropFuture = ref.watch(_cropFetchProvider(cropId));
    final costsAsync = ref.watch(_cropCostsProvider(cropId));
    final calcsAsync = ref.watch(_cropPriceCalcsProvider(cropId));

    return cropFuture.when(
      loading: () => const _LoadingShell(),
      error: (e, _) => _ErrorShell(message: tr('ত্রুটি: $e', 'Error: $e')),
      data: (crop) {
        if (crop == null) {
          return _ErrorShell(message: tr('ফসল খুঁজে পাওয়া যায়নি', 'Crop not found'));
        }
        final costs = costsAsync.valueOrNull ?? const <CostRecord>[];
        final calcs =
            calcsAsync.valueOrNull ?? const <PriceCalculation>[];
        return AppScaffold(
          title: tr('${crop.cropName} — ইতিহাস', '${crop.cropName} — History'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SummaryCard(crop: crop),
              const SizedBox(height: 20),
              SectionHeader(title: tr('ন্যায্য মূল্যের গতিপথ', 'Fair-price trend')),
              const SizedBox(height: 12),
              _FairPriceChartCard(calcs: calcs),
              const SizedBox(height: 20),
              SectionHeader(title: tr('খরচের ইতিহাস', 'Cost history')),
              const SizedBox(height: 12),
              if (costsAsync.isLoading && costs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (costs.isEmpty)
                _EmptyBox(
                  icon: Icons.receipt_long_outlined,
                  label: tr('এখনও কোনো খরচের রেকর্ড নেই', 'No cost records yet'),
                )
              else
                ...costs.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _CostRecordCard(record: c),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ── Providers (scoped to this screen) ──────────────────────────────────────
//
// Declared here instead of `farmer_providers.dart` because crop history is
// the only caller; keeping them colocated avoids polluting the shared
// provider surface.

final _cropFetchProvider =
    FutureProvider.family<Crop?, String>((ref, cropId) async {
  return ref.watch(cropRepositoryProvider).fetch(cropId);
});

final _cropCostsProvider =
    StreamProvider.family<List<CostRecord>, String>((ref, cropId) {
  return ref.watch(cropRepositoryProvider).watchCosts(cropId);
});

final _cropPriceCalcsProvider =
    StreamProvider.family<List<PriceCalculation>, String>((ref, cropId) {
  return ref.watch(cropRepositoryProvider).watchPriceCalculations(cropId);
});

// ── Summary tile ───────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.crop});
  final Crop crop;

  @override
  Widget build(BuildContext context) {
    final hasFair = crop.fairPriceLow > 0 || crop.fairPriceHigh > 0;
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
            crop.variety.isEmpty ? crop.cropName : '${crop.cropName} — ${crop.variety}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: tr('বর্তমান খরচ/কেজি', 'Current cost/kg'),
                  value: crop.costPerKg > 0
                      ? Bn.perKg(crop.costPerKg)
                      : '—',
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  label: tr('ন্যায্য মূল্যের পরিসর', 'Fair price range'),
                  value: hasFair
                      ? Bn.priceRange(crop.fairPriceLow, crop.fairPriceHigh)
                      : '—',
                  color: AppColors.accentLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _StatTile(
            label: tr('সর্বশেষ বাজার দর', 'Latest market rate'),
            value: crop.marketPrice > 0
                ? Bn.perKg(crop.marketPrice)
                : '—',
            color: AppColors.statBlue,
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Fair-price line chart ─────────────────────────────────────────────────

class _FairPriceChartCard extends StatelessWidget {
  const _FairPriceChartCard({required this.calcs});
  final List<PriceCalculation> calcs;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: SizedBox(
        height: 220,
        child: calcs.isEmpty
            ? Center(
                child: Text(
                  tr('এখনও কোনো ন্যায্য মূল্যের হিসাব নেই', 'No fair-price calculations yet'),
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              )
            : _buildChart(),
      ),
    );
  }

  Widget _buildChart() {
    final lowSpots = <FlSpot>[];
    final highSpots = <FlSpot>[];
    double maxY = 0;
    double minY = double.infinity;
    for (var i = 0; i < calcs.length; i++) {
      final c = calcs[i];
      lowSpots.add(FlSpot(i.toDouble(), c.fairPriceLow));
      highSpots.add(FlSpot(i.toDouble(), c.fairPriceHigh));
      if (c.fairPriceHigh > maxY) maxY = c.fairPriceHigh;
      if (c.fairPriceLow < minY) minY = c.fairPriceLow;
    }
    if (minY == double.infinity) minY = 0;
    // Pad the y-range so the lines don't sit on the chart edge. Guard
    // against a single-point series where min == max.
    final double pad = (maxY - minY).abs() < 1
        ? (maxY == 0 ? 10.0 : maxY * 0.2)
        : (maxY - minY) * 0.2;
    final chartMin = (minY - pad).clamp(0.0, double.infinity).toDouble();
    final chartMax = maxY + pad;
    final interval =
        ((chartMax - chartMin) / 3).clamp(1.0, double.infinity).toDouble();
    // fl_chart needs minX != maxX; when only one calc exists, widen the
    // range slightly so the single dot renders centered.
    final maxX = calcs.length == 1 ? 1.0 : (calcs.length - 1).toDouble();

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: maxX,
        minY: chartMin,
        maxY: chartMax,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: interval,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: interval,
              getTitlesWidget: (v, _) => Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  Bn.d(v.round()),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= calcs.length) {
                  return const SizedBox.shrink();
                }
                final d = calcs[idx].createdAt;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    Bn.d('${d.day}/${d.month}'),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: lowSpots,
            isCurved: false,
            color: AppColors.textSecondary,
            barWidth: 2,
            dotData: const FlDotData(show: true),
          ),
          LineChartBarData(
            spots: highSpots,
            isCurved: false,
            color: AppColors.accent,
            barWidth: 3,
            dotData: const FlDotData(show: true),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (items) => items
                .map(
                  (it) => LineTooltipItem(
                    Bn.taka(it.y),
                    const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}

// ── Cost record card ──────────────────────────────────────────────────────

class _CostRecordCard extends StatelessWidget {
  const _CostRecordCard({required this.record});
  final CostRecord record;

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
          Row(
            children: [
              const Icon(
                Icons.event_note_outlined,
                size: 18,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                formatDateBn(record.createdAt),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                Bn.taka(record.totalCost),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Row(label: tr('বীজের খরচ', 'Seed cost'), amount: record.seedCost),
          _Row(label: tr('সারের খরচ', 'Fertilizer cost'), amount: record.fertilizerCost),
          _Row(label: tr('শ্রমিক খরচ', 'Labour cost'), amount: record.laborCost),
          _Row(label: tr('পরিবহন খরচ', 'Transport cost'), amount: record.transportCost),
          _Row(label: tr('অন্যান্য খরচ', 'Other cost'), amount: record.otherCost),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  tr('মোট খরচ', 'Total cost'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                Bn.taka(record.totalCost),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.amount});
  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Text(
            Bn.taka(amount),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Small shells for loading/error + empty ────────────────────────────────

class _LoadingShell extends StatelessWidget {
  const _LoadingShell();
  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: tr('ইতিহাস', 'History'),
      child: const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class _ErrorShell extends StatelessWidget {
  const _ErrorShell({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: tr('ইতিহাস', 'History'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            message,
            style: const TextStyle(color: AppColors.error),
          ),
        ),
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.textMuted, size: 36),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
