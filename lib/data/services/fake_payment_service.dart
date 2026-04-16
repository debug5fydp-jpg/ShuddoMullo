import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/transaction.dart';

/// Simulated payment gateway for the thesis demo.
///
/// Per the thesis brief: the UI shows bKash / Nagad / SSLCommerz options
/// but NO real API is integrated. The flow is:
///   1. user taps Pay
///   2. processing animation shown (3s)
///   3. transaction marked success
///   4. record persisted to `transactions` collection in Firestore
///
/// The method never fails in the demo — the supervisor should see a
/// consistent happy-path during the presentation.
class FakePaymentService {
  FakePaymentService(this._firestore);

  final FirebaseFirestore _firestore;

  Future<PaymentTransaction> simulatePayment({
    required String orderId,
    required String payerId,
    required String payeeId,
    required double amount,
    required PaymentMethod method,
  }) async {
    // Artificial latency — mirrors a real gateway's processing step and
    // lets the UI show the "processing" animation for a moment.
    await Future<void>.delayed(const Duration(seconds: 3));

    final txId = _generateTransactionId(method);
    final now = DateTime.now();

    final tx = PaymentTransaction(
      id: '', // Firestore will assign the document id
      transactionId: txId,
      orderId: orderId,
      payerId: payerId,
      payeeId: payeeId,
      amount: amount,
      method: method,
      status: TransactionStatus.success,
      timestamp: now,
    );

    final doc = await _firestore.collection('transactions').add(tx.toMap());

    // Stamp the order as paid so the farmer sees "পেমেন্ট স্ট্যাটাস: প্রাপ্ত ✓".
    await _firestore
        .collection('orders')
        .doc(orderId)
        .set({'paid': true}, SetOptions(merge: true));

    return PaymentTransaction(
      id: doc.id,
      transactionId: tx.transactionId,
      orderId: tx.orderId,
      payerId: tx.payerId,
      payeeId: tx.payeeId,
      amount: tx.amount,
      method: tx.method,
      status: tx.status,
      timestamp: tx.timestamp,
    );
  }

  String _generateTransactionId(PaymentMethod method) {
    final prefix = switch (method) {
      PaymentMethod.bkash => 'BKS',
      PaymentMethod.nagad => 'NGD',
      PaymentMethod.sslcommerz => 'SSL',
    };
    final rand = math.Random();
    final body = List.generate(8, (_) => rand.nextInt(10)).join();
    return '$prefix$body';
  }
}
