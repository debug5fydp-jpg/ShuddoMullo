import 'package:cloud_firestore/cloud_firestore.dart';

/// Per-crop cost breakdown entered by the farmer. The thesis spec lists five
/// cost components; [totalCost] is always seed+fertilizer+labor+transport+other.
class CostRecord {
  const CostRecord({
    required this.id,
    required this.cropId,
    required this.farmerId,
    required this.seedCost,
    required this.fertilizerCost,
    required this.laborCost,
    required this.transportCost,
    required this.otherCost,
    required this.createdAt,
  });

  final String id;
  final String cropId;
  final String farmerId;
  final double seedCost;
  final double fertilizerCost;
  final double laborCost;
  final double transportCost;
  final double otherCost;
  final DateTime createdAt;

  /// Sum of the five components — exposed both in code and stored for ease
  /// of Firestore-side filtering (saves an extra read on the dashboard).
  double get totalCost =>
      seedCost + fertilizerCost + laborCost + transportCost + otherCost;

  factory CostRecord.fromMap(String id, Map<String, dynamic> m) {
    return CostRecord(
      id: id,
      cropId: m['cropId'] as String? ?? '',
      farmerId: m['farmerId'] as String? ?? '',
      seedCost: (m['seedCost'] as num?)?.toDouble() ?? 0,
      fertilizerCost: (m['fertilizerCost'] as num?)?.toDouble() ?? 0,
      laborCost: (m['laborCost'] as num?)?.toDouble() ?? 0,
      transportCost: (m['transportCost'] as num?)?.toDouble() ?? 0,
      otherCost: (m['otherCost'] as num?)?.toDouble() ?? 0,
      createdAt:
          (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'cropId': cropId,
        'farmerId': farmerId,
        'seedCost': seedCost,
        'fertilizerCost': fertilizerCost,
        'laborCost': laborCost,
        'transportCost': transportCost,
        'otherCost': otherCost,
        'totalCost': totalCost,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}
