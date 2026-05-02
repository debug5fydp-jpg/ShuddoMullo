import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../data/models/transaction.dart';
import '../../../data/services/providers.dart';

/// Bottom sheet that asks the user to pick a simulated payment method and
/// then runs the 3-second fake-payment flow. Returns the created
/// [PaymentTransaction] so callers can show a success screen.
Future<PaymentTransaction?> showPaymentSheet(
  BuildContext context, {
  required String orderId,
  required String payerId,
  required String payeeId,
  required double amount,
}) {
  return showModalBottomSheet<PaymentTransaction?>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _PaymentSheet(
      orderId: orderId,
      payerId: payerId,
      payeeId: payeeId,
      amount: amount,
    ),
  );
}

class _PaymentSheet extends ConsumerStatefulWidget {
  const _PaymentSheet({
    required this.orderId,
    required this.payerId,
    required this.payeeId,
    required this.amount,
  });

  final String orderId;
  final String payerId;
  final String payeeId;
  final double amount;

  @override
  ConsumerState<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends ConsumerState<_PaymentSheet> {
  PaymentMethod _method = PaymentMethod.bkash;
  bool _processing = false;

  Future<void> _pay() async {
    setState(() => _processing = true);
    final tx = await ref.read(fakePaymentServiceProvider).simulatePayment(
          orderId: widget.orderId,
          payerId: widget.payerId,
          payeeId: widget.payeeId,
          amount: widget.amount,
          method: _method,
        );
    if (!mounted) return;
    Navigator.pop(context, tx);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: _processing
              ? const _Processing()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Text(
                      S.paymentMethods,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.accentBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Text(
                            '৳',
                            style: TextStyle(
                              color: AppColors.accent,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              height: 1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tr(
                                'পরিশোধ্য: ${Bn.taka(widget.amount)}',
                                'Payable: ${Bn.taka(widget.amount)}',
                              ),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _MethodTile(
                      method: PaymentMethod.bkash,
                      title: 'bKash',
                      subtitle: tr('মোবাইল ব্যাংকিং', 'Mobile Banking'),
                      bg: AppColors.bkashBg,
                      fg: AppColors.bkashPink,
                      groupValue: _method,
                      onChanged: (v) => setState(() => _method = v),
                    ),
                    _MethodTile(
                      method: PaymentMethod.nagad,
                      title: 'Nagad',
                      subtitle: tr('মোবাইল ব্যাংকিং', 'Mobile Banking'),
                      bg: AppColors.nagadBg,
                      fg: AppColors.nagadOrange,
                      groupValue: _method,
                      onChanged: (v) => setState(() => _method = v),
                    ),
                    _MethodTile(
                      method: PaymentMethod.sslcommerz,
                      title: 'SSLCommerz',
                      subtitle: tr('কার্ড ও ব্যাংক', 'Card & Bank'),
                      bg: AppColors.bankBg,
                      fg: AppColors.bankBlue,
                      groupValue: _method,
                      onChanged: (v) => setState(() => _method = v),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr(
                        '⚠️ এটি একটি ডেমো। কোনো আসল পেমেন্ট নেওয়া হবে না।',
                        '⚠️ This is a demo. No real payment will be taken.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OrganicButton(
                      label: S.payNow,
                      icon: Icons.payments_outlined,
                      size: OrganicButtonSize.large,
                      fullWidth: true,
                      onPressed: _pay,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.method,
    required this.title,
    required this.subtitle,
    required this.bg,
    required this.fg,
    required this.groupValue,
    required this.onChanged,
  });

  final PaymentMethod method;
  final String title;
  final String subtitle;
  final Color bg;
  final Color fg;
  final PaymentMethod groupValue;
  final ValueChanged<PaymentMethod> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = method == groupValue;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => onChanged(method),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.phone_android, color: fg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style:
                            const TextStyle(fontWeight: FontWeight.w800)),
                    Text(subtitle,
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 13)),
                  ],
                ),
              ),
              Radio<PaymentMethod>(
                value: method,
                groupValue: groupValue,
                activeColor: AppColors.accent,
                onChanged: (v) => v != null ? onChanged(v) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Processing extends StatelessWidget {
  const _Processing();
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 12),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.accentBg,
            shape: BoxShape.circle,
          ),
          child: const Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(
              color: AppColors.accent,
              strokeWidth: 3,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          S.processingPayment,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
