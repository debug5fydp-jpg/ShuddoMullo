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

  /// Kicks off Google sign-in. Returns the existing profile if the user
  /// has signed in with Google before (or signed up with email and has
  /// the same email); returns null to signal the UI should show the
  /// complete-profile flow.
  Future<UserProfile?> signInWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      final profile =
          await _ref.read(authRepositoryProvider).signInWithGoogle();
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

  /// Changes the signed-in user's password. Does not touch controller
  /// state — the calling screen handles its own submit/error UI.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _ref.read(authRepositoryProvider).changePassword(
            currentPassword: currentPassword,
            newPassword: newPassword,
          );

  Future<void> sendEmailVerificationLink() =>
      _ref.read(authRepositoryProvider).sendEmailVerificationLink();

  Future<bool> reloadAndCheckEmailVerified() =>
      _ref.read(authRepositoryProvider).reloadAndCheckEmailVerified();

  Future<UserProfile> completeGoogleProfile({
    required UserRole role,
    required String name,
    required String phone,
    required String village,
    required String union,
    String? photoUrl,
  }) async {
    state = const AsyncValue.loading();
    try {
      final profile =
          await _ref.read(authRepositoryProvider).completeGoogleProfile(
                role: role,
                name: name,
                phone: phone,
                village: village,
                union: union,
                photoUrl: photoUrl,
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
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<void>>(
  (ref) => AuthController(ref),
);
