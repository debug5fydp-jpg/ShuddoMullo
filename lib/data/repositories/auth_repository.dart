import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_profile.dart';

const _googleOauthClientId =
    '984932756097-o9rs9v7rstujulmpmm7l6m77nukq4a6l.apps.googleusercontent.com';

/// Thin wrapper around FirebaseAuth + the `/users/{uid}` document.
///
/// All auth flows go through here so screens never touch FirebaseAuth
/// directly — makes it easy to swap for a mock during widget tests and
/// keeps signup/role-creation atomic (user + profile doc created together).
class AuthRepository {
  AuthRepository(this._auth, this._firestore, {GoogleSignIn? google})
      // On web we authenticate via FirebaseAuth.signInWithPopup, which
      // already routes through Firebase's own OAuth handler — touching
      // the google_sign_in package on web initialises GSI on the page
      // with our local-dev clientId and steals the popup's redirect URI
      // (Error 400: redirect_uri_mismatch on any non-localhost origin).
      // Skip the constructor entirely on web; `_google` stays null and
      // is only used inside the kIsWeb=false branch of signInWithGoogle.
      : _google = google ??
            (kIsWeb
                ? null
                : GoogleSignIn(
                    serverClientId: _googleOauthClientId,
                    scopes: const ['email', 'profile'],
                  ));

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn? _google;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserProfile?> fetchProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserProfile.fromMap(uid, doc.data()!);
  }

  Stream<UserProfile?> watchProfile(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snap) =>
            snap.exists ? UserProfile.fromMap(uid, snap.data()!) : null);
  }

  Future<UserProfile> signUp({
    required String email,
    required String password,
    required String name,
    required String phone,
    required UserRole role,
    required String village,
    required String union,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = cred.user!.uid;

    final profile = UserProfile(
      uid: uid,
      role: role,
      name: name,
      phone: phone,
      email: email,
      village: village,
      union: union,
      createdAt: DateTime.now(),
      // Brand-new accounts start at zero across the board — ratings and
      // success-rate grow from genuine activity, not an inflated bootstrap
      // value that made every fresh buyer look like a 5-star veteran.
      totalOrders: 0,
      rating: 0,
      successRate: 0,
    );

    await _firestore.collection('users').doc(uid).set(profile.toMap());

    // Denormalized role-specific collection for easier querying on admin
    // analytics (total farmers, total buyers).
    final roleCollection = switch (role) {
      UserRole.farmer => 'farmers',
      UserRole.buyer => 'buyers',
      UserRole.admin => 'admins',
    };
    await _firestore
        .collection(roleCollection)
        .doc(uid)
        .set({'uid': uid, 'createdAt': Timestamp.now()});

    return profile;
  }

  Future<UserProfile?> signIn({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return fetchProfile(cred.user!.uid);
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<void> signOut() async {
    // Also disconnect from Google — otherwise the next sign-in button tap
    // auto-returns the cached account instead of letting the user switch.
    // _google is null on web because we don't initialise the GSI plugin
    // there; FirebaseAuth.signOut alone handles the popup flow.
    try {
      await _google?.signOut();
    } catch (_) {/* ignore — Google session may not exist */}
    await _auth.signOut();
  }

  /// Runs the Google OAuth consent flow, exchanges the resulting id-token
  /// for a Firebase credential, and signs the user in. Returns the
  /// Firestore [UserProfile] if one already exists (returning user); null
  /// if this is a brand-new Google account and the caller should send the
  /// user through the complete-profile flow (role select + village / union
  /// / phone).
  ///
  /// Two code paths:
  ///   • **Mobile** uses the google_sign_in package — native Google
  ///     account picker, returns an idToken/accessToken pair we hand to
  ///     Firebase Auth.
  ///   • **Web** uses Firebase Auth's built-in `signInWithPopup` flow.
  ///     Avoids the GSI "origin_mismatch" error by riding Firebase's
  ///     own authorized domains (localhost / firebaseapp.com / web.app
  ///     are pre-authorized for the project) instead of the JS origins
  ///     on the standalone OAuth client.
  Future<UserProfile?> signInWithGoogle() async {
    final UserCredential cred;
    if (kIsWeb) {
      try {
        final provider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile')
          ..setCustomParameters({'prompt': 'select_account'});
        cred = await _auth.signInWithPopup(provider);
      } on FirebaseAuthException catch (e) {
        // popup-closed-by-user / cancelled-popup-request → treat the
        // same as the user cancelling on mobile so the caller's UX
        // branch (silent dismissal) still applies.
        if (e.code == 'popup-closed-by-user' ||
            e.code == 'cancelled-popup-request') {
          throw FirebaseAuthException(
            code: 'cancelled',
            message: 'Google সাইন ইন বাতিল করা হয়েছে',
          );
        }
        rethrow;
      }
    } else {
      final account = await _google!.signIn();
      if (account == null) {
        throw FirebaseAuthException(
          code: 'cancelled',
          message: 'Google সাইন ইন বাতিল করা হয়েছে',
        );
      }
      final auth = await account.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: auth.idToken,
        accessToken: auth.accessToken,
      );
      cred = await _auth.signInWithCredential(credential);
    }

    final uid = cred.user!.uid;
    // Profile doc may not exist yet for first-time Google sign-ins —
    // the caller is responsible for detecting this and routing to the
    // complete-profile screen.
    return fetchProfile(uid);
  }

  /// Finalises a profile for a Google-authenticated user once they've
  /// picked a role and filled in their village / union / phone.
  /// [photoUrl] overrides the Google-provided avatar when the user uploaded
  /// their own during the complete-profile flow.
  Future<UserProfile> completeGoogleProfile({
    required UserRole role,
    required String name,
    required String phone,
    required String village,
    required String union,
    String? photoUrl,
  }) async {
    final user = _auth.currentUser!;
    final profile = UserProfile(
      uid: user.uid,
      role: role,
      name: name.trim().isNotEmpty ? name : (user.displayName ?? ''),
      phone: phone,
      email: user.email,
      village: village,
      union: union,
      createdAt: DateTime.now(),
      profilePhotoUrl: photoUrl ?? user.photoURL,
      totalOrders: 0,
      // Google signup path — same honest zero defaults as the email
      // flow. Previously seeded 5.0 / 100 here, which made every first
      // Google-authed buyer look like a 5-star veteran.
      rating: 0,
      successRate: 0,
    );
    await _firestore.collection('users').doc(user.uid).set(profile.toMap());

    final roleCollection = switch (role) {
      UserRole.farmer => 'farmers',
      UserRole.buyer => 'buyers',
      UserRole.admin => 'admins',
    };
    await _firestore
        .collection(roleCollection)
        .doc(user.uid)
        .set({'uid': user.uid, 'createdAt': Timestamp.now()});

    return profile;
  }

  Future<void> updateProfile(UserProfile profile) async {
    await _firestore
        .collection('users')
        .doc(profile.uid)
        .set(profile.toMap(), SetOptions(merge: true));
  }

  Future<void> setBlocked(String uid, bool blocked) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .set({'blocked': blocked}, SetOptions(merge: true));
  }

  /// Admin-only: flip the `nidVerified` flag on someone else's profile.
  /// Client-side guard only — Firestore rules still require `isAdmin()` on
  /// the `/users/{uid}` update path.
  Future<void> setNidVerified(String uid, bool verified) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .set({'nidVerified': verified}, SetOptions(merge: true));
  }

  /// In-app password change for email/password users. Google-provider
  /// accounts don't have a Firebase-managed password, so we reject them
  /// early with a clear Bangla message instead of a generic
  /// `requires-recent-login` from the server.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser!;
    final isGoogle =
        user.providerData.any((p) => p.providerId == 'google.com');
    if (isGoogle) {
      throw FirebaseAuthException(
        code: 'google-account',
        message: 'Google অ্যাকাউন্টের পাসওয়ার্ড পরিবর্তন করা যাবে না',
      );
    }
    final credential = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
  }

  /// Triggers Firebase's email-verification mail to the current user.
  Future<void> sendEmailVerificationLink() async {
    await _auth.currentUser!.sendEmailVerification();
  }

  /// Forces a refresh of the Firebase user object and returns whether the
  /// email is now verified — used by the "check" button after the user
  /// clicks the link in their inbox.
  Future<bool> reloadAndCheckEmailVerified() async {
    await _auth.currentUser!.reload();
    return _auth.currentUser!.emailVerified;
  }
}
