import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../core/widgets/web_header.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../data/models/crop.dart';
import '../../../data/models/transaction.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/services/pricing_service.dart';
import '../../../data/services/providers.dart';
import '../../updates/presentation/update_check_bootstrap.dart';
import '../providers/admin_providers.dart';

/// Admin dashboard — four count tiles + three charts:
///   • Bar: crops created per week (last 8 weeks)
///   • Pie: transaction totals split by payment method
///   • Line: daily transaction volume over the last 14 days
///
/// All charts auto-rebuild as the underlying Firestore streams tick.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users =
        ref.watch(adminUsersStreamProvider).valueOrNull ?? const <UserProfile>[];
    final orders = ref.watch(adminOrdersStreamProvider).valueOrNull ?? const [];
    final crops =
        ref.watch(adminCropsStreamProvider).valueOrNull ?? const <Crop>[];
    final txs = ref.watch(adminTransactionsStreamProvider).valueOrNull ??
        const <PaymentTransaction>[];

    final farmers = users.where((u) => u.role == UserRole.farmer).length;
    final buyers = users.where((u) => u.role == UserRole.buyer).length;

    final webHeader = isWebHeaderActive(context);
    return UpdateCheckBootstrap(
      child: Scaffold(
      backgroundColor: AppColors.background,
      // Suppress the AppBar on web wide — global WebHeader carries the
      // bell, the drawer/sign-out menu, and the role tabs already.
      appBar: webHeader
          ? null
          : AppBar(
              title: Text(S.adminDashboard),
              actions: const [
                // NID-submission / new-crop pings land in the shared inbox so
                // the bell's unread count is how admins see incoming review
                // requests without having to poll the user list. Logout sits
                // in the drawer (same as farmer + buyer) so it isn't
                // duplicated here.
                NotificationBell(),
              ],
            ),
      drawer: webHeader ? null : const AppDrawer(),
      body: ResponsiveBody(
        child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            S.analytics,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          // 4-across stat tiles on wide screens, 2x2 on narrower ones,
          // stacked on phones — collapses gracefully because each tile
          // is sized as a fraction of the available width.
          LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              // Phones (≤600 px) keep their original 2x2 grid — only
              // wide screens go to 4-across.
              final cols = w >= 900 ? 4 : 2;
              const gap = 12.0;
              final tileW = (w - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  SizedBox(
                    width: tileW,
                    child: _StatTile(
                      icon: Icons.grass,
                      iconColor: AppColors.accent,
                      bg: AppColors.accentBg,
                      value: Bn.d(farmers),
                      label: S.totalFarmers,
                      onTap: () =>
                          context.push('/admin/users?role=farmer'),
                    ),
                  ),
                  SizedBox(
                    width: tileW,
                    child: _StatTile(
                      icon: Icons.local_shipping,
                      iconColor: AppColors.statOrange,
                      bg: AppColors.statOrangeBg,
                      value: Bn.d(buyers),
                      label: S.totalBuyers,
                      onTap: () =>
                          context.push('/admin/users?role=buyer'),
                    ),
                  ),
                  SizedBox(
                    width: tileW,
                    child: _StatTile(
                      icon: Icons.assignment,
                      iconColor: AppColors.statBlue,
                      bg: AppColors.statBlueBg,
                      value: Bn.d(orders.length),
                      label: S.totalOrders,
                      onTap: () => context.push('/admin/transactions'),
                    ),
                  ),
                  SizedBox(
                    width: tileW,
                    child: _StatTile(
                      icon: Icons.eco,
                      iconColor: AppColors.statPurple,
                      bg: AppColors.statPurpleBg,
                      value: Bn.d(crops.length),
                      label: S.totalCrops,
                      onTap: () => context.push('/admin/listings'),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),

          // ── Charts ───────────────────────────────────────────────────
          // Wide screens: 2 columns of charts (bar + pie), 3rd chart
          // (line) full-width below. Narrow: stacked.
          LayoutBuilder(
            builder: (context, c) {
              final twoCol = c.maxWidth >= 900;
              const gap = 12.0;
              return Column(
                children: [
                  if (twoCol)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _ChartCard(
                            title: tr(
                                'সাপ্তাহিক ফসল লিস্টিং (গত ৮ সপ্তাহ)',
                                'Weekly crop listings (last 8 weeks)'),
                            child: _CropsPerWeekChart(crops: crops),
                          ),
                        ),
                        const SizedBox(width: gap),
                        Expanded(
                          child: _ChartCard(
                            title: tr(
                                'লেনদেন — পেমেন্ট পদ্ধতি অনুযায়ী',
                                'Transactions — by payment method'),
                            child: _PaymentMethodPie(txs: txs),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    _ChartCard(
                      title: tr('সাপ্তাহিক ফসল লিস্টিং (গত ৮ সপ্তাহ)',
                          'Weekly crop listings (last 8 weeks)'),
                      child: _CropsPerWeekChart(crops: crops),
                    ),
                    const SizedBox(height: gap),
                    _ChartCard(
                      title: tr('লেনদেন — পেমেন্ট পদ্ধতি অনুযায়ী',
                          'Transactions — by payment method'),
                      child: _PaymentMethodPie(txs: txs),
                    ),
                  ],
                  const SizedBox(height: gap),
                  _ChartCard(
                    title: tr('দৈনিক লেনদেনের পরিমাণ (গত ১৪ দিন)',
                        'Daily transaction volume (last 14 days)'),
                    child: _DailyVolumeChart(txs: txs),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 24),
          const _GlobalMarginCard(),
          const SizedBox(height: 24),
          Text(
            tr('পরিচালনা', 'Management'),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          _Link(
            icon: Icons.people_outline,
            label: S.allUsers,
            onTap: () => context.push('/admin/users'),
          ),
          _Link(
            icon: Icons.storefront_outlined,
            label: S.allListings,
            onTap: () => context.push('/admin/listings'),
          ),
          _Link(
            icon: Icons.receipt_long_outlined,
            label: S.transactions,
            onTap: () => context.push('/admin/transactions'),
          ),
        ],
      ),
      ),
      ),
    );
  }
}

// ── Chart card wrapper ─────────────────────────────────────────────────────

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              )),
          const SizedBox(height: 12),
          SizedBox(height: 190, child: child),
        ],
      ),
    );
  }
}

// ── Bar chart — crops per week ─────────────────────────────────────────────

class _CropsPerWeekChart extends StatelessWidget {
  const _CropsPerWeekChart({required this.crops});
  final List<Crop> crops;

  @override
  Widget build(BuildContext context) {
    final buckets = cropsPerWeek(crops);
    final maxY = (buckets.fold<int>(0, (a, b) => a > b ? a : b)).toDouble();
    final chartMax = maxY == 0 ? 4.0 : (maxY * 1.25);

    return BarChart(
      BarChartData(
        maxY: chartMax,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: chartMax / 4,
              getTitlesWidget: (v, _) => Text(
                Bn.d(v.round()),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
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
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (v, _) {
                // v is 0..7 (oldest..newest). Show label as "-Nw" in Bn.
                final weeksAgo = (buckets.length - 1) - v.toInt();
                final text =
                    weeksAgo == 0 ? tr('এখন', 'Now') : '${Bn.d(weeksAgo)} ${tr('স', 'w')}';
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    text,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < buckets.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: buckets[i].toDouble(),
                  color: AppColors.accentLight,
                  width: 14,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ── Pie chart — transaction method split ───────────────────────────────────

class _PaymentMethodPie extends StatelessWidget {
  const _PaymentMethodPie({required this.txs});
  final List<PaymentTransaction> txs;

  @override
  Widget build(BuildContext context) {
    final byMethod = transactionsByMethod(txs);
    final total = byMethod.values.fold<double>(0, (a, b) => a + b);

    if (total == 0) {
      return Center(
        child: Text(
          tr('এখনো কোনো লেনদেন নেই', 'No transactions yet'),
          style: const TextStyle(color: AppColors.textMuted),
        ),
      );
    }

    Color colorFor(PaymentMethod m) => switch (m) {
          PaymentMethod.bkash => AppColors.bkashPink,
          PaymentMethod.nagad => AppColors.nagadOrange,
          PaymentMethod.sslcommerz => AppColors.bankBlue,
        };
    String labelFor(PaymentMethod m) => switch (m) {
          PaymentMethod.bkash => 'bKash',
          PaymentMethod.nagad => 'Nagad',
          PaymentMethod.sslcommerz => 'SSLCommerz',
        };

    final sections = <PieChartSectionData>[];
    byMethod.forEach((method, amount) {
      if (amount <= 0) return;
      final pct = (amount / total) * 100;
      sections.add(
        PieChartSectionData(
          value: amount,
          color: colorFor(method),
          radius: 60,
          title: '${Bn.d(pct.round())}%',
          titleStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      );
    });

    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sections: sections,
              sectionsSpace: 2,
              centerSpaceRadius: 30,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final entry in byMethod.entries)
                if (entry.value > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: colorFor(entry.key),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            labelFor(entry.key),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          Bn.taka(entry.value),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Line chart — daily transaction volume ──────────────────────────────────

class _DailyVolumeChart extends StatelessWidget {
  const _DailyVolumeChart({required this.txs});
  final List<PaymentTransaction> txs;

  @override
  Widget build(BuildContext context) {
    final series = dailyTotals(txs, days: 14);
    final maxV = series.fold<double>(
        0, (a, b) => b.total > a ? b.total : a);
    final chartMax = maxV == 0 ? 1000.0 : maxV * 1.2;
    final interval = chartMax / 3;

    final spots = [
      for (var i = 0; i < series.length; i++)
        FlSpot(i.toDouble(), series[i].total),
    ];

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (series.length - 1).toDouble(),
        minY: 0,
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
              reservedSize: 44,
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
              reservedSize: 24,
              interval: 2,
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= series.length) {
                  return const SizedBox.shrink();
                }
                final d = series[idx].day;
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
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
            spots: spots,
            isCurved: true,
            color: AppColors.accent,
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.accentBg,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stat tiles + management links ──────────────────────────────────────────

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.bg,
    required this.value,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color bg;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 16),
          // Fraunces (en) / Noto (bn) numeral — big chiselled display
          // digit. Reads like a magazine stat callout instead of a
          // generic dashboard counter.
          Text(
            value,
            style: AppType.numeral(
              size: 40,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          // Tracked small-caps label so each tile reads as part of the
          // same editorial spread as the headline above it.
          Text(
            label.toUpperCase(),
            style: AppType.eyebrow(
              size: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return tile;
    // Material ancestor so InkWell's splash ink has something to draw on.
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: tile,
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Global platform-margin control. Streams the current value out
/// of `/config/platform.marginPercent`, lets admin slide 0–5%, and
/// on save fans the new value out to every active crop in a batch
/// write so buyers see the new price on the next snapshot.
class _GlobalMarginCard extends ConsumerStatefulWidget {
  const _GlobalMarginCard();

  @override
  ConsumerState<_GlobalMarginCard> createState() =>
      _GlobalMarginCardState();
}

class _GlobalMarginCardState extends ConsumerState<_GlobalMarginCard> {
  /// User-controlled slider value. Null until the first snapshot of
  /// the global setting arrives, after which we lock onto whatever
  /// admin most recently saved (or pulled-down via another tab).
  double? _draft;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final marginAsync = ref.watch(platformMarginProvider);
    return marginAsync.when(
      loading: () => const _CardShell(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      error: (e, _) => _CardShell(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            tr('সেটিংস লোড করা যায়নি: $e', 'Could not load settings: $e'),
            style: const TextStyle(color: AppColors.error),
          ),
        ),
      ),
      data: (saved) {
        // Seed once + after each successful save (which republishes
        // the stream value).
        _draft ??= saved.clamp(
          PricingService.kMinMarginPercent,
          PricingService.kMaxMarginPercent,
        );
        final draft = _draft!;
        final dirty = (draft - saved).abs() > 0.001;

        return _CardShell(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.percent, color: AppColors.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('গ্লোবাল প্ল্যাটফর্ম মার্জিন',
                          'Global platform margin'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${Bn.d(draft.toStringAsFixed(0))}%',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                tr(
                  'নতুন ফসলের ডিফল্ট মার্জিন। সংরক্ষণ করলে চলমান সব লিস্টিং নতুন মার্জিনে আপডেট হবে।',
                  'Default margin for new listings. Saving applies the new value to every active listing immediately.',
                ),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              Slider(
                value: draft,
                min: PricingService.kMinMarginPercent,
                max: PricingService.kMaxMarginPercent,
                divisions:
                    (PricingService.kMaxMarginPercent).round(),
                activeColor: AppColors.accent,
                onChanged: _saving
                    ? null
                    : (v) => setState(() => _draft = v),
              ),
              const SizedBox(height: 8),
              OrganicButton(
                label: tr('মার্জিন সংরক্ষণ করুন', 'Save margin'),
                icon: Icons.save_outlined,
                size: OrganicButtonSize.medium,
                fullWidth: true,
                loading: _saving,
                onPressed: dirty
                    ? () async {
                        setState(() => _saving = true);
                        try {
                          await ref
                              .read(platformConfigRepositoryProvider)
                              .setPlatformMargin(draft);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(tr(
                                'গ্লোবাল মার্জিন আপডেট হয়েছে',
                                'Global margin updated',
                              )),
                            ),
                          );
                        } on Object catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(tr('ত্রুটি: $e',
                                  'Error: $e')),
                            ),
                          );
                        } finally {
                          if (mounted) {
                            setState(() => _saving = false);
                          }
                        }
                      }
                    : null,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}
