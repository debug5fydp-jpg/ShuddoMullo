import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/transaction.dart';

/// Read-only access to the `transactions` collection for the admin panel
/// and the buyer/farmer income history views. Writes happen via
/// [FakePaymentService] which owns the simulated-payment flow.
class TransactionRepository {
  TransactionRepository(this._firestore);

  final FirebaseFirestore _firestore;

  /// Admin-only stream — lists the latest 200 transactions globally.
  /// Firestore rules permit this when the caller is admin; regular users
  /// must use [watchForUser] instead, which filters per document and so
  /// passes the per-doc rule.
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

  /// Transactions where [uid] is either the payer or the payee. Firestore
  /// can't express an OR across two different equality-filtered fields in
  /// a single query, and the rules refuse an unfiltered `watchAll` read
  /// from non-admin users (per-doc read rule requires payerId OR payeeId
  /// to match the caller). So we run two narrow queries in parallel —
  /// each passes the rule cleanly because every doc it returns already
  /// has the caller as payer or payee — and merge them in memory.
  Stream<List<PaymentTransaction>> watchForUser(String uid) {
    final controller = StreamController<List<PaymentTransaction>>();
    var asPayer = <PaymentTransaction>[];
    var asPayee = <PaymentTransaction>[];

    void emit() {
      // Dedupe by doc id in case a tx ever has payerId == payeeId (self
      // payment edge case) or if both queries race to include the same
      // record.
      final byId = <String, PaymentTransaction>{};
      for (final t in [...asPayer, ...asPayee]) {
        byId[t.id] = t;
      }
      final combined = byId.values.toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      if (!controller.isClosed) controller.add(combined);
    }

    // onError forwards Firestore failures (index-building, permission,
    // network) to the single controller so the screen can react with an
    // AsyncValue.error state instead of the log filling with uncaught
    // async exceptions. If EITHER query is erroring we still prefer to
    // surface whatever data the other one has already delivered — an
    // empty result beats a frozen spinner. So we only emit-error when
    // both sides have nothing.
    Object? lastError1;
    Object? lastError2;

    void maybeError() {
      if (lastError1 != null &&
          lastError2 != null &&
          asPayer.isEmpty &&
          asPayee.isEmpty &&
          !controller.isClosed) {
        controller.addError(lastError1!);
      }
    }

    final sub1 = _firestore
        .collection('transactions')
        .where('payerId', isEqualTo: uid)
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots()
        .listen(
      (snap) {
        lastError1 = null;
        asPayer = snap.docs
            .map((d) => PaymentTransaction.fromMap(d.id, d.data()))
            .toList();
        emit();
      },
      onError: (Object err, StackTrace st) {
        lastError1 = err;
        maybeError();
      },
    );

    final sub2 = _firestore
        .collection('transactions')
        .where('payeeId', isEqualTo: uid)
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots()
        .listen(
      (snap) {
        lastError2 = null;
        asPayee = snap.docs
            .map((d) => PaymentTransaction.fromMap(d.id, d.data()))
            .toList();
        emit();
      },
      onError: (Object err, StackTrace st) {
        lastError2 = err;
        maybeError();
      },
    );

    controller.onCancel = () async {
      await sub1.cancel();
      await sub2.cancel();
    };

    return controller.stream;
  }
}
