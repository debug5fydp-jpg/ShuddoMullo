import 'package:cloud_firestore/cloud_firestore.dart';

/// Simulated payment methods. Real APIs are intentionally NOT integrated —
/// the thesis brief is explicit that payments are simulated for the demo.
enum PaymentMethod { bkash, nagad, sslcommerz }

PaymentMethod paymentMethodFrom(String? s) => switch (s) {
      'nagad' => PaymentMethod.nagad,
      'sslcommerz' => PaymentMethod.sslcommerz,
      _ => PaymentMethod.bkash,
    };

enum TransactionStatus { pending, success, failed }

TransactionStatus txStatusFrom(String? s) => switch (s) {
      'success' => TransactionStatus.success,
      'failed' => TransactionStatus.failed,
      _ => TransactionStatus.pending,
    };

class PaymentTransaction {
  const PaymentTransaction({
    required this.id,
    required this.transactionId,
    required this.orderId,
    required this.payerId,
    required this.payeeId,
    required this.amount,
    required this.method,
    required this.status,
    required this.timestamp,
  });

  final String id;
  final String transactionId; // human-readable id shown in UI
  final String orderId;
  final String payerId;
  final String payeeId;
  final double amount;
  final PaymentMethod method;
  final TransactionStatus status;
  final DateTime timestamp;

  factory PaymentTransaction.fromMap(String id, Map<String, dynamic> m) {
    return PaymentTransaction(
      id: id,
      transactionId: m['transactionId'] as String? ?? '',
      orderId: m['orderId'] as String? ?? '',
      payerId: m['payerId'] as String? ?? '',
      payeeId: m['payeeId'] as String? ?? '',
      amount: (m['amount'] as num?)?.toDouble() ?? 0,
      method: paymentMethodFrom(m['method'] as String?),
      status: txStatusFrom(m['status'] as String?),
      timestamp:
          (m['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'transactionId': transactionId,
        'orderId': orderId,
        'payerId': payerId,
        'payeeId': payeeId,
        'amount': amount,
        'method': method.name,
        'status': status.name,
        'timestamp': Timestamp.fromDate(timestamp),
      };
}
