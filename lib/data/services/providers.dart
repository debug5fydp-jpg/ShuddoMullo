import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_profile.dart';
import '../repositories/auth_repository.dart';
import '../repositories/crop_repository.dart';
import '../repositories/order_repository.dart';
import '../repositories/transaction_repository.dart';
import '../repositories/user_repository.dart';
import 'cloudinary_service.dart';
import 'fair_price_service.dart';
import 'fake_payment_service.dart';
import 'notification_service.dart';

/// Root Riverpod providers for every Firebase-backed service + repository.
/// Screens depend on these indirectly — they watch `currentUserProvider` or
/// any of the repositories — so nothing below this file knows about
/// Firebase directly.

// ── Firebase SDK singletons ────────────────────────────────────────────────

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (_) => FirebaseAuth.instance,
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (_) => FirebaseFirestore.instance,
);

final firebaseMessagingProvider = Provider<FirebaseMessaging>(
  (_) => FirebaseMessaging.instance,
);

// ── Domain services ────────────────────────────────────────────────────────

final fairPriceServiceProvider = Provider<FairPriceService>(
  (_) => const FairPriceService(),
);

final fakePaymentServiceProvider = Provider<FakePaymentService>(
  (ref) => FakePaymentService(ref.watch(firestoreProvider)),
);

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(
    ref.watch(firestoreProvider),
    ref.watch(firebaseMessagingProvider),
  ),
);

final cloudinaryServiceProvider = Provider<CloudinaryService>(
  (_) => CloudinaryService(),
);

// ── Repositories ───────────────────────────────────────────────────────────

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(firebaseAuthProvider),
    ref.watch(firestoreProvider),
  ),
);

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(ref.watch(firestoreProvider)),
);

final cropRepositoryProvider = Provider<CropRepository>(
  (ref) => CropRepository(
    ref.watch(firestoreProvider),
    pricing: ref.watch(fairPriceServiceProvider),
  ),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(
    ref.watch(firestoreProvider),
    ref.watch(notificationServiceProvider),
    ref.watch(userRepositoryProvider),
  ),
);

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(ref.watch(firestoreProvider)),
);

// ── Auth state ─────────────────────────────────────────────────────────────

/// Firebase auth state — null when signed out.
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

/// The current signed-in user's Firestore profile. Null while loading /
/// signed out. Downstream screens branch on `role` to decide which shell
/// to render (farmer vs buyer vs admin).
final currentUserProvider = StreamProvider<UserProfile?>((ref) {
  final auth = ref.watch(authStateProvider);
  return auth.when(
    data: (user) {
      if (user == null) return Stream<UserProfile?>.value(null);
      return ref.watch(authRepositoryProvider).watchProfile(user.uid);
    },
    loading: () => Stream<UserProfile?>.value(null),
    error: (_, __) => Stream<UserProfile?>.value(null),
  );
});
