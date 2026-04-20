import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';

/// Read-only user queries used by the admin panel (the user's own profile
/// lives in AuthRepository). Kept here so the admin dashboard can list
/// users, filter by role, and stream counts without going through auth.
class UserRepository {
  UserRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Stream<List<UserProfile>> watchAll() {
    return _users
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => UserProfile.fromMap(d.id, d.data()))
            .toList());
  }

  Stream<List<UserProfile>> watchByRole(UserRole role) {
    return _users
        .where('role', isEqualTo: roleToString(role))
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => UserProfile.fromMap(d.id, d.data()))
            .toList());
  }

  Future<UserProfile?> fetch(String uid) async {
    final doc = await _users.doc(uid).get();
    return doc.exists ? UserProfile.fromMap(uid, doc.data()!) : null;
  }

  /// One-shot list of every admin's uid. Used by fan-out paths (e.g.
  /// notify every admin when a farmer lists a new crop so today's
  /// market price can be stamped on it).
  Future<List<String>> fetchAdminUids() async {
    final snap =
        await _users.where('role', isEqualTo: roleToString(UserRole.admin)).get();
    return snap.docs.map((d) => d.id).toList();
  }
}
