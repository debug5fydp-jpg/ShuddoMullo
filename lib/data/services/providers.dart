import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_profile.dart';
import '../repositories/auth_repository.dart';
import '../repositories/crop_repository.dart';
import '../repositories/order_repository.dart';
import '../repositories/platform_config_repository.dart';
import '../repositories/support_chat_repository.dart';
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

final supportChatRepositoryProvider = Provider<SupportChatRepository>(
  (ref) => SupportChatRepository(
    ref.watch(firestoreProvider),
    ref.watch(notificationServiceProvider),
    ref.watch(userRepositoryProvider),
  ),
);

final platformConfigRepositoryProvider =
    Provider<PlatformConfigRepository>(
  (ref) => PlatformConfigRepository(ref.watch(firestoreProvider)),
);

/// Streams the global platform margin (percent). Falls back to the
/// hardcoded default when the admin hasn't configured anything yet.
final platformMarginProvider = StreamProvider<double>(
  (ref) =>
      ref.watch(platformConfigRepositoryProvider).watchPlatformMargin(),
);

// ── Auth state ─────────────────────────────────────────────────────────────

/// Firebase auth state — null when signed out.
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

/// The current signed-in user's Firestore profile. Stays in *loading*
/// while we don't yet know — emitting `null` synchronously here would
/// trick the router's `/complete-profile` gate into firing on every
/// refresh and right after Continue-with-Google, because Riverpod
/// would set `hasValue: true, value: null` long before Firestore has
/// even subscribed to the user's doc. Downstream screens branch on
/// `role` to decide which shell to render (farmer / buyer / admin).
final currentUserProvider = StreamProvider<UserProfile?>((ref) {
  final auth = ref.watch(authStateProvider);
  return auth.when(
    data: (user) {
      // Signed out → emit null; the redirect treats this as "show
      // public landing / role select."
      if (user == null) return Stream<UserProfile?>.value(null);
      return ref.watch(authRepositoryProvider).watchProfile(user.uid);
    },
    // Auth still resolving — keep the provider in loading state.
    loading: () => _pendingProfileStream(ref),
    error: (_, __) => _pendingProfileStream(ref),
  );
});

/// Stream that never emits or closes, so a `StreamProvider` watching
/// it stays in `AsyncValue.loading()` rather than collapsing to
/// `data(null)`. The completer is finished on dispose so the
/// underlying future doesn't leak.
Stream<UserProfile?> _pendingProfileStream(Ref ref) {
  final completer = Completer<UserProfile?>();
  ref.onDispose(() {
    if (!completer.isCompleted) completer.complete(null);
  });
  return Stream.fromFuture(completer.future);
}
