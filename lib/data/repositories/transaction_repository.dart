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

  /// Returns transactions where the given [uid] appears as either payer or
  /// payee. Firestore's query API can't express an OR across two different
  /// fields with equality filters, so we reuse the broader [watchAll] stream
  /// and filter in memory. This caps at the 200 most recent transactions,
  /// which is plenty for the demo's income-history view.
  Stream<List<PaymentTransaction>> watchForUser(String uid) {
    return watchAll().map((all) => all
        .where((t) => t.payerId == uid || t.payeeId == uid)
        .toList());
  }
}
