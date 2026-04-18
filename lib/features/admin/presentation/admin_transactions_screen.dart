import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../data/models/transaction.dart';
import '../providers/admin_providers.dart';

class AdminTransactionsScreen extends ConsumerWidget {
  const AdminTransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Use the file-scoped adminTransactionsStreamProvider instead of
    // inlining a fresh StreamProvider here — an inline provider gets a
    // new identity on every build and never settles into a steady
    // subscription, so .valueOrNull hangs at null forever.
    final txs = ref
            .watch(adminTransactionsStreamProvider)
            .valueOrNull ??
        const <PaymentTransaction>[];
    return AppScaffold(
      title: S.transactions,
      child: Column(
        children: txs.map((t) {
          final methodName = switch (t.method) {
            PaymentMethod.bkash => 'bKash',
            PaymentMethod.nagad => 'Nagad',
            PaymentMethod.sslcommerz => 'SSLCommerz',
          };
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => context.push('/admin/transactions/${t.id}'),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.accentBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.receipt_long,
                          color: AppColors.accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.transactionId,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 15)),
                          Text('$methodName  •  ${timeAgoBn(t.timestamp)}',
                              style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13)),
                        ],
                      ),
                    ),
                    Text(
                      Bn.taka(t.amount),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.accent,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right,
                        color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
