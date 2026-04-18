import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../data/models/transaction.dart';
import '../../../data/services/providers.dart';

/// Stream of transactions the signed-in user participated in, as either
/// payer or payee. Lifted here (instead of being created inline inside
/// the screen's build method) so Riverpod reuses the same provider
/// identity across rebuilds — the previous inline
/// `ref.watch(StreamProvider.autoDispose(...))` pattern spawned a fresh
/// provider every build, which resubscribed the underlying Firestore
/// query repeatedly and never let the UI see an emitted value.
final _userTransactionsProvider =
    StreamProvider.autoDispose<List<PaymentTransaction>>((ref) {
  final me = ref.watch(currentUserProvider).valueOrNull;
  if (me == null) return Stream.value(const <PaymentTransaction>[]);
  return ref.watch(transactionRepositoryProvider).watchForUser(me.uid);
});

/// Shared income / payment history screen for farmers and buyers. Lists
/// every transaction the signed-in user participated in (as payer OR
/// payee), with a running total split by direction at the top.
class IncomeHistoryScreen extends ConsumerWidget {
  const IncomeHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final txs = ref.watch(_userTransactionsProvider).valueOrNull ??
        const <PaymentTransaction>[];

    double received = 0;
    double paid = 0;
    for (final t in txs) {
      if (t.status != TransactionStatus.success) continue;
      if (t.payeeId == me.uid) received += t.amount;
      if (t.payerId == me.uid) paid += t.amount;
    }

    return AppScaffold(
      title: tr('আয়ের ইতিহাস', 'Income History'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SummaryHeader(received: received, paid: paid),
          const SizedBox(height: 16),
          if (txs.isEmpty)
            const _EmptyState()
          else
            ...txs.map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _TxTile(tx: t, currentUid: me.uid),
                )),
        ],
      ),
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  const _SummaryHeader({required this.received, required this.paid});
  final double received;
  final double paid;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            label: tr('মোট প্রাপ্তি', 'Total Received'),
            amount: received,
            icon: Icons.south_west,
            color: AppColors.success,
            bg: AppColors.accentBg,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            label: tr('মোট প্রদান', 'Total Paid'),
            amount: paid,
            icon: Icons.north_east,
            color: AppColors.error,
            bg: AppColors.statusRejectedBg,
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
    required this.bg,
  });

  final String label;
  final double amount;
  final IconData icon;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            Bn.taka(amount),
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TxTile extends StatelessWidget {
  const _TxTile({required this.tx, required this.currentUid});
  final PaymentTransaction tx;
  final String currentUid;

  @override
  Widget build(BuildContext context) {
    final methodName = switch (tx.method) {
      PaymentMethod.bkash => 'bKash',
      PaymentMethod.nagad => 'Nagad',
      PaymentMethod.sslcommerz => 'SSLCommerz',
    };
    final isIncoming = tx.payeeId == currentUid;
    final amountColor = isIncoming ? AppColors.success : AppColors.error;
    final amountPrefix = isIncoming ? '+' : '−';
    final shortOrder = tx.orderId.isEmpty
        ? '—'
        : (tx.orderId.length <= 8
            ? tx.orderId
            : tx.orderId.substring(0, 8));

    return Container(
      padding: const EdgeInsets.all(14),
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
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.accentBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isIncoming
                      ? Icons.arrow_downward
                      : Icons.arrow_upward,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('অর্ডার #${Bn.d(shortOrder)}',
                          'Order #${Bn.d(shortOrder)}'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$methodName  •  ${timeAgoBn(tx.timestamp)}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$amountPrefix${Bn.taka(tx.amount)}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: amountColor,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: _TxStatusChip(status: tx.status),
          ),
        ],
      ),
    );
  }
}

class _TxStatusChip extends StatelessWidget {
  const _TxStatusChip({required this.status});
  final TransactionStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (status) {
      TransactionStatus.success => (
        AppColors.accentBg,
        AppColors.accent,
        tr('সফল', 'Success'),
      ),
      TransactionStatus.pending => (
        AppColors.statusPendingBg,
        AppColors.statusDiscussion,
        tr('প্রক্রিয়াধীন', 'Pending'),
      ),
      TransactionStatus.failed => (
        AppColors.statusRejectedBg,
        AppColors.error,
        tr('ব্যর্থ', 'Failed'),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.receipt_long, size: 48, color: AppColors.textMuted),
          const SizedBox(height: 12),
          Text(
            tr('কোনো লেনদেন পাওয়া যায়নি', 'No transactions found'),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
