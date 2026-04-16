import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/transaction.dart';

/// Read-only access to the `transactions` collection for the admin panel
/// and the buyer/farmer income history views. Writes happen via
/// [FakePaymentService] which owns the simulated-payment flow.
class TransactionRepository {
  TransactionRepository(this._firestore);

  final FirebaseFirestore _firestore;

  Stream<List<PaymentTransaction>> watchAll() {
    return _firestore
        .collection('transactions')
        .orderBy('timestamp', descending: true)
        .limit(200)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => PaymentTransaction.fromMap(d.id, d.data()))
            .toList());
  }

  Stream<List<PaymentTransaction>> watchForUser(String uid) {
    return _firestore
        .collection('transactions')
        .where('payeeId', isEqualTo: uid)
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => PaymentTransaction.fromMap(d.id, d.data()))
            .toList());
  }
}
