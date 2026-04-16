import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_profile.dart';

/// Thin wrapper around FirebaseAuth + the `/users/{uid}` document.
///
/// All auth flows go through here so screens never touch FirebaseAuth
/// directly — makes it easy to swap for a mock during widget tests and
/// keeps signup/role-creation atomic (user + profile doc created together).
class AuthRepository {
  AuthRepository(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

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
      // Default demo stats for new buyers — zeroed out, grow from activity.
      totalOrders: 0,
      rating: role == UserRole.buyer ? 5.0 : 0,
      successRate: role == UserRole.buyer ? 100 : 0,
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

  Future<void> signOut() => _auth.signOut();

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
}
