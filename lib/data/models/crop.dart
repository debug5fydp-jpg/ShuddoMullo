import 'package:cloud_firestore/cloud_firestore.dart';

/// A crop record owned by a single farmer. Lifecycle:
///   draft  → farmer is still adding costs
///   active → visible on marketplace, buyers can send requests
///   sold   → a buyer's request was accepted
enum CropStatus { draft, active, sold }

CropStatus cropStatusFromString(String? s) => switch (s) {
      'draft' => CropStatus.draft,
      'sold' => CropStatus.sold,
      _ => CropStatus.active,
    };

class Crop {
  const Crop({
    required this.id,
    required this.farmerId,
    required this.cropName,
    required this.variety,
    required this.landAcres,
    required this.expectedYieldKg,
    required this.quantityKg,
    required this.location,
    required this.createdAt,
    this.status = CropStatus.active,
    this.costPerKg = 0,
    this.listedPricePerKg = 0,
    this.fairPriceLow = 0,
    this.fairPriceHigh = 0,
    this.marketPrice = 0,
    this.qualityLabel, // "ভালো" | "মাঝারি" | "নিম্ন"
    this.imageUrl,
  });

  final String id;
  final String farmerId;
  final String cropName;
  final String variety;
  final double landAcres;
  final double expectedYieldKg;
  final double quantityKg;
  final String location;
  final DateTime createdAt;
  final CropStatus status;
  final double costPerKg;
  final double listedPricePerKg;
  final double fairPriceLow;
  final double fairPriceHigh;
  final double marketPrice;
  final String? qualityLabel;
  final String? imageUrl;

  Crop copyWith({
    CropStatus? status,
    double? costPerKg,
    double? listedPricePerKg,
    double? fairPriceLow,
    double? fairPriceHigh,
    double? marketPrice,
    double? quantityKg,
    String? qualityLabel,
    String? imageUrl,
  }) {
    return Crop(
      id: id,
      farmerId: farmerId,
      cropName: cropName,
      variety: variety,
      landAcres: landAcres,
      expectedYieldKg: expectedYieldKg,
      quantityKg: quantityKg ?? this.quantityKg,
      location: location,
      createdAt: createdAt,
      status: status ?? this.status,
      costPerKg: costPerKg ?? this.costPerKg,
      listedPricePerKg: listedPricePerKg ?? this.listedPricePerKg,
      fairPriceLow: fairPriceLow ?? this.fairPriceLow,
      fairPriceHigh: fairPriceHigh ?? this.fairPriceHigh,
      marketPrice: marketPrice ?? this.marketPrice,
      qualityLabel: qualityLabel ?? this.qualityLabel,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  factory Crop.fromMap(String id, Map<String, dynamic> m) {
    return Crop(
      id: id,
      farmerId: m['farmerId'] as String? ?? '',
      cropName: m['cropName'] as String? ?? '',
      variety: m['variety'] as String? ?? '',
      landAcres: (m['landAcres'] as num?)?.toDouble() ?? 0,
      expectedYieldKg: (m['expectedYieldKg'] as num?)?.toDouble() ?? 0,
      quantityKg: (m['quantityKg'] as num?)?.toDouble() ?? 0,
      location: m['location'] as String? ?? '',
      createdAt:
          (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: cropStatusFromString(m['status'] as String?),
      costPerKg: (m['costPerKg'] as num?)?.toDouble() ?? 0,
      listedPricePerKg:
          (m['listedPricePerKg'] as num?)?.toDouble() ?? 0,
      fairPriceLow: (m['fairPriceLow'] as num?)?.toDouble() ?? 0,
      fairPriceHigh: (m['fairPriceHigh'] as num?)?.toDouble() ?? 0,
      marketPrice: (m['marketPrice'] as num?)?.toDouble() ?? 0,
      qualityLabel: m['qualityLabel'] as String?,
      imageUrl: m['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'farmerId': farmerId,
        'cropName': cropName,
        'variety': variety,
        'landAcres': landAcres,
        'expectedYieldKg': expectedYieldKg,
        'quantityKg': quantityKg,
        'location': location,
        'createdAt': Timestamp.fromDate(createdAt),
        'status': status.name,
        'costPerKg': costPerKg,
        'listedPricePerKg': listedPricePerKg,
        'fairPriceLow': fairPriceLow,
        'fairPriceHigh': fairPriceHigh,
        'marketPrice': marketPrice,
        if (qualityLabel != null) 'qualityLabel': qualityLabel,
        if (imageUrl != null) 'imageUrl': imageUrl,
      };
}
