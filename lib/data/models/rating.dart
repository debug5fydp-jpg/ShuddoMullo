import 'package:cloud_firestore/cloud_firestore.dart';

/// A one-shot rating left by one party on an order for the counter-party
/// (farmer rates buyer, or buyer rates farmer) after the order is
/// completed. Feeds the rolling average stored on [UserProfile.rating].
class Rating {
  const Rating({
    required this.id,
    required this.orderId,
    required this.raterId,
    required this.rateeId,
    required this.stars,
    required this.createdAt,
    this.comment,
  });

  final String id;
  final String orderId;
  final String raterId;
  final String rateeId;
  final int stars;
  final String? comment;
  final DateTime createdAt;

  Rating copyWith({
    int? stars,
    String? comment,
  }) {
    return Rating(
      id: id,
      orderId: orderId,
      raterId: raterId,
      rateeId: rateeId,
      stars: stars ?? this.stars,
      comment: comment ?? this.comment,
      createdAt: createdAt,
    );
  }

  factory Rating.fromMap(String id, Map<String, dynamic> m) {
    return Rating(
      id: id,
      orderId: m['orderId'] as String? ?? '',
      raterId: m['raterId'] as String? ?? '',
      rateeId: m['rateeId'] as String? ?? '',
      stars: (m['stars'] as num?)?.toInt() ?? 0,
      comment: m['comment'] as String?,
      createdAt:
          (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'orderId': orderId,
        'raterId': raterId,
        'rateeId': rateeId,
        'stars': stars,
        if (comment != null && comment!.isNotEmpty) 'comment': comment,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}
