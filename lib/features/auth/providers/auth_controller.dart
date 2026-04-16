import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/user_profile.dart';
import '../../../data/services/providers.dart';

/// Encapsulates signup / signin / signout side-effects so screens stay dumb
/// and call `ref.read(authControllerProvider.notifier).signIn(...)`.
class AuthController extends StateNotifier<AsyncValue<void>> {
  AuthController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  Future<UserProfile> signUp({
    required String email,
    required String password,
    required String name,
    required String phone,
    required UserRole role,
    required String village,
    required String union,
  }) async {
    state = const AsyncValue.loading();
    try {
      final profile = await _ref.read(authRepositoryProvider).signUp(
            email: email,
            password: password,
            name: name,
            phone: phone,
            role: role,
            village: village,
            union: union,
          );
      await _ref
          .read(notificationServiceProvider)
          .subscribeForUser(profile.uid);
      state = const AsyncValue.data(null);
      return profile;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<UserProfile?> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final profile = await _ref.read(authRepositoryProvider).signIn(
            email: email,
            password: password,
          );
      if (profile != null) {
        await _ref
            .read(notificationServiceProvider)
            .subscribeForUser(profile.uid);
      }
      state = const AsyncValue.data(null);
      return profile;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> signOut() async {
    final uid = _ref.read(authRepositoryProvider).currentUser?.uid;
    if (uid != null) {
      await _ref.read(notificationServiceProvider).unsubscribeForUser(uid);
    }
    await _ref.read(authRepositoryProvider).signOut();
  }

  Future<void> sendPasswordReset(String email) =>
      _ref.read(authRepositoryProvider).sendPasswordReset(email);
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<void>>(
  (ref) => AuthController(ref),
);
