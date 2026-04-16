import 'package:cloud_firestore/cloud_firestore.dart';

/// Lifecycle of a buyer (middleman) trip. Planned → in-progress once the
/// buyer actually sets off → completed when all stops are done.
enum TripStatus {
  planned,
  inProgress,
  completed,
}

TripStatus tripStatusFrom(String? s) => switch (s) {
      'inProgress' => TripStatus.inProgress,
      'completed' => TripStatus.completed,
      _ => TripStatus.planned,
    };

/// A buyer's planned pickup-and-delivery route for a single day — where
/// they'll go, what they expect to buy, and their budget. Written by the
/// owning buyer only.
class Trip {
  const Trip({
    required this.id,
    required this.buyerId,
    required this.title,
    required this.date,
    required this.regions,
    required this.plannedCropNames,
    required this.budget,
    required this.status,
    required this.createdAt,
    this.notes,
  });

  final String id;
  final String buyerId;
  final String title;
  final DateTime date;
  final List<String> regions;
  final List<String> plannedCropNames;
  final double budget;
  final String? notes;
  final TripStatus status;
  final DateTime createdAt;

  Trip copyWith({
    String? title,
    DateTime? date,
    List<String>? regions,
    List<String>? plannedCropNames,
    double? budget,
    String? notes,
    TripStatus? status,
  }) {
    return Trip(
      id: id,
      buyerId: buyerId,
      title: title ?? this.title,
      date: date ?? this.date,
      regions: regions ?? this.regions,
      plannedCropNames: plannedCropNames ?? this.plannedCropNames,
      budget: budget ?? this.budget,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  factory Trip.fromMap(String id, Map<String, dynamic> m) {
    return Trip(
      id: id,
      buyerId: m['buyerId'] as String? ?? '',
      title: m['title'] as String? ?? '',
      date: (m['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      regions: (m['regions'] as List?)?.cast<String>() ?? const [],
      plannedCropNames:
          (m['plannedCropNames'] as List?)?.cast<String>() ?? const [],
      budget: (m['budget'] as num?)?.toDouble() ?? 0,
      notes: m['notes'] as String?,
      status: tripStatusFrom(m['status'] as String?),
      createdAt:
          (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'buyerId': buyerId,
        'title': title,
        'date': Timestamp.fromDate(date),
        'regions': regions,
        'plannedCropNames': plannedCropNames,
        'budget': budget,
        if (notes != null && notes!.isNotEmpty) 'notes': notes,
        'status': status.name,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}
