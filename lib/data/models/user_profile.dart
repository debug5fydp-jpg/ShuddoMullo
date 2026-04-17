import 'package:cloud_firestore/cloud_firestore.dart';

/// The three roles supported by the app. Everywhere role-based logic is
/// needed it branches on this enum.
enum UserRole { farmer, buyer, admin }

UserRole roleFromString(String? raw) => switch (raw) {
      'farmer' => UserRole.farmer,
      'buyer' => UserRole.buyer,
      'admin' => UserRole.admin,
      _ => UserRole.farmer,
    };

String roleToString(UserRole role) => role.name;

/// Where a user stands in the NID verification flow. `pending` means the
/// user has uploaded an NID image but an admin hasn't flipped
/// `nidVerified=true` yet.
enum NidStatus { notSubmitted, pending, verified }

/// Shared profile used by all three roles. Optional fields (nid, farmSize,
/// rating etc.) live here so we can show one profile screen regardless of
/// role — the screen reads the fields relevant to the role.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.role,
    required this.name,
    required this.phone,
    required this.village,
    required this.union,
    required this.createdAt,
    this.email,
    this.profilePhotoUrl,
    this.nidNumber,
    this.nidVerified = false,
    this.nidImageUrl,
    this.totalLandAcres,
    this.bkashNumber,
    this.nagadNumber,
    this.bankAccount,
    this.blocked = false,
    // Buyer-specific demo stats shown on the middleman profile.
    this.totalOrders = 0,
    this.rating = 0,
    this.successRate = 0,
    this.ratingCount,
  });

  final String uid;
  final UserRole role;
  final String name;
  final String phone;
  final String? email;
  final String village;
  final String union;
  final DateTime createdAt;
  final String? profilePhotoUrl;
  final String? nidNumber;
  final bool nidVerified;
  final String? nidImageUrl;
  final double? totalLandAcres;
  final String? bkashNumber;
  final String? nagadNumber;
  final String? bankAccount;
  final bool blocked;
  final int totalOrders;
  final double rating;
  final int successRate;

  /// Number of ratings that have contributed to the rolling [rating]
  /// average. Nullable because older profiles pre-date the rating flow;
  /// treat `null` as `0` for the first rating.
  final int? ratingCount;

  bool get isFarmer => role == UserRole.farmer;
  bool get isBuyer => role == UserRole.buyer;
  bool get isAdmin => role == UserRole.admin;

  /// Derived NID state used by profile screens and the verification flow.
  NidStatus get nidStatus {
    if (nidVerified) return NidStatus.verified;
    if (nidImageUrl != null) return NidStatus.pending;
    return NidStatus.notSubmitted;
  }

  UserProfile copyWith({
    String? name,
    String? phone,
    String? village,
    String? union,
    String? profilePhotoUrl,
    String? nidNumber,
    bool? nidVerified,
    String? nidImageUrl,
    double? totalLandAcres,
    String? bkashNumber,
    String? nagadNumber,
    String? bankAccount,
    bool? blocked,
    int? totalOrders,
    double? rating,
    int? successRate,
    int? ratingCount,
  }) {
    return UserProfile(
      uid: uid,
      role: role,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email,
      village: village ?? this.village,
      union: union ?? this.union,
      createdAt: createdAt,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      nidNumber: nidNumber ?? this.nidNumber,
      nidVerified: nidVerified ?? this.nidVerified,
      nidImageUrl: nidImageUrl ?? this.nidImageUrl,
      totalLandAcres: totalLandAcres ?? this.totalLandAcres,
      bkashNumber: bkashNumber ?? this.bkashNumber,
      nagadNumber: nagadNumber ?? this.nagadNumber,
      bankAccount: bankAccount ?? this.bankAccount,
      blocked: blocked ?? this.blocked,
      totalOrders: totalOrders ?? this.totalOrders,
      rating: rating ?? this.rating,
      successRate: successRate ?? this.successRate,
      ratingCount: ratingCount ?? this.ratingCount,
    );
  }

  factory UserProfile.fromMap(String uid, Map<String, dynamic> m) {
    return UserProfile(
      uid: uid,
      role: roleFromString(m['role'] as String?),
      name: m['name'] as String? ?? '',
      phone: m['phone'] as String? ?? '',
      email: m['email'] as String?,
      village: m['village'] as String? ?? '',
      union: m['union'] as String? ?? '',
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      profilePhotoUrl: m['profilePhotoUrl'] as String?,
      nidNumber: m['nidNumber'] as String?,
      nidVerified: m['nidVerified'] as bool? ?? false,
      nidImageUrl: m['nidImageUrl'] as String?,
      totalLandAcres: (m['totalLandAcres'] as num?)?.toDouble(),
      bkashNumber: m['bkashNumber'] as String?,
      nagadNumber: m['nagadNumber'] as String?,
      bankAccount: m['bankAccount'] as String?,
      blocked: m['blocked'] as bool? ?? false,
      totalOrders: (m['totalOrders'] as num?)?.toInt() ?? 0,
      rating: (m['rating'] as num?)?.toDouble() ?? 0,
      successRate: (m['successRate'] as num?)?.toInt() ?? 0,
      ratingCount: (m['ratingCount'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toMap() => {
        'role': roleToString(role),
        'name': name,
        'phone': phone,
        if (email != null) 'email': email,
        'village': village,
        'union': union,
        'createdAt': Timestamp.fromDate(createdAt),
        if (profilePhotoUrl != null) 'profilePhotoUrl': profilePhotoUrl,
        if (nidNumber != null) 'nidNumber': nidNumber,
        'nidVerified': nidVerified,
        if (nidImageUrl != null) 'nidImageUrl': nidImageUrl,
        if (totalLandAcres != null) 'totalLandAcres': totalLandAcres,
        if (bkashNumber != null) 'bkashNumber': bkashNumber,
        if (nagadNumber != null) 'nagadNumber': nagadNumber,
        if (bankAccount != null) 'bankAccount': bankAccount,
        'blocked': blocked,
        'totalOrders': totalOrders,
        'rating': rating,
        'successRate': successRate,
        if (ratingCount != null) 'ratingCount': ratingCount,
      };
}
