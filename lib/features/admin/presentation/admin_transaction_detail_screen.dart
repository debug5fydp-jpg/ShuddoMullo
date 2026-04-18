import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../data/models/transaction.dart';
import '../providers/admin_providers.dart';

/// Admin drill-down for a single payment transaction. Reached from
/// `/admin/transactions/:transactionId`. Shows the full doc plus buyer +
/// farmer names (resolved via adminUserProvider) and a copy-to-clipboard
/// button for the related order id — the demo doesn't deep-link orders.
class AdminTransactionDetailScreen extends ConsumerWidget {
  const AdminTransactionDetailScreen({super.key, required this.transactionId});
  final String transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tx = ref.watch(adminTransactionProvider(transactionId));

    if (tx == null) {
      // Provider returns null either while the underlying stream is still
      // loading or when the id genuinely isn't in the list. Either way we
      // show the same "not found" surface — admin lands here from the list
      // so the stream is almost always primed by the time we arrive.
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: Text(tr('লেনদেন', 'Transaction'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              tr('লেনদেন পাওয়া যায়নি', 'Transaction not found'),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      );
    }

    final payer = ref.watch(adminUserProvider(tx.payerId)).valueOrNull;
    final payee = ref.watch(adminUserProvider(tx.payeeId)).valueOrNull;

    return AppScaffold(
      title: tr('লেনদেন বিস্তারিত', 'Transaction details'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hero panel — amount + method + status chip
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.accentBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  Bn.taka(tx.amount),
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_methodLabel(tx.method)}  •  ${timeAgoBn(tx.timestamp)}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _TxStatusChip(status: tx.status),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Fact table — one row per field
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _InfoRow(label: tr('লেনদেন আইডি', 'Transaction ID'), value: tx.transactionId),
                const Divider(),
                _InfoRow(
                  label: tr('অর্ডার আইডি', 'Order ID'),
                  value: tx.orderId,
                  trailing: _CopyButton(text: tx.orderId),
                ),
                const Divider(),
                _InfoRow(
                  label: tr('প্রেরক', 'Sender'),
                  value: payer?.name ?? tx.payerId,
                ),
                const Divider(),
                _InfoRow(
                  label: tr('প্রাপক', 'Recipient'),
                  value: payee?.name ?? tx.payeeId,
                ),
                const Divider(),
                _InfoRow(
                  label: tr('পরিমাণ', 'Amount'),
                  value: Bn.taka(tx.amount),
                ),
                const Divider(),
                _InfoRow(
                  label: tr('পদ্ধতি', 'Method'),
                  value: _methodLabel(tx.method),
                ),
                const Divider(),
                _InfoRow(
                  label: tr('তারিখ', 'Date'),
                  value: '${formatDateBn(tx.timestamp)} '
                      '${formatTime12(tx.timestamp)}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _methodLabel(PaymentMethod m) => switch (m) {
        PaymentMethod.bkash => 'bKash',
        PaymentMethod.nagad => 'Nagad',
        PaymentMethod.sslcommerz => 'SSLCommerz',
      };
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.trailing,
  });
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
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
              value.isEmpty ? '—' : value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 6),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _CopyButton extends StatelessWidget {
  const _CopyButton({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.copy, size: 18, color: AppColors.accent),
      tooltip: tr('কপি করুন', 'Copy'),
      onPressed: text.isEmpty
          ? null
          : () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(tr('কপি করা হয়েছে', 'Copied'))),
              );
            },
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
        tr('প্রক্রিয়াধীন', 'Processing'),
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
