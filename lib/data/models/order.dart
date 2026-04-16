import 'package:cloud_firestore/cloud_firestore.dart';

/// Purchase-request / order status. The mockups colour each status
/// distinctly — see [StatusChip] for the visual mapping.
enum OrderStatus {
  pending,      // newly sent by a buyer
  discussion,   // negotiation in progress
  accepted,     // farmer confirmed
  rejected,     // farmer rejected
  pickup,       // buyer en-route to pick up
  transport,    // goods in transit to buyer
  completed,    // delivered + paid
}

OrderStatus orderStatusFrom(String? s) => switch (s) {
      'pending' => OrderStatus.pending,
      'discussion' => OrderStatus.discussion,
      'accepted' => OrderStatus.accepted,
      'rejected' => OrderStatus.rejected,
      'pickup' => OrderStatus.pickup,
      'transport' => OrderStatus.transport,
      'completed' => OrderStatus.completed,
      _ => OrderStatus.pending,
    };

enum DeliveryMode { buyerPickup, farmerDeliver }

DeliveryMode deliveryModeFrom(String? s) => switch (s) {
      'farmerDeliver' => DeliveryMode.farmerDeliver,
      _ => DeliveryMode.buyerPickup,
    };

class PurchaseOrder {
  const PurchaseOrder({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    required this.farmerId,
    required this.farmerName,
    required this.cropId,
    required this.cropName,
    required this.quantityKg,
    required this.offeredPricePerKg,
    required this.status,
    required this.createdAt,
    this.farmerLocation = '',
    this.buyerLocation = '',
    this.farmerPhone = '',
    this.buyerPhone = '',
    this.deliveryMode = DeliveryMode.buyerPickup,
    this.pickupAt,
    this.deliverAt,
    this.paid = false,
    this.margin = 0, // buyer-side margin shown in the middleman list
  });

  final String id;
  final String buyerId;
  final String buyerName;
  final String farmerId;
  final String farmerName;
  final String cropId;
  final String cropName;
  final double quantityKg;
  final double offeredPricePerKg;
  final OrderStatus status;
  final DateTime createdAt;
  final String farmerLocation;
  final String buyerLocation;
  final String farmerPhone;
  final String buyerPhone;
  final DeliveryMode deliveryMode;
  final DateTime? pickupAt;
  final DateTime? deliverAt;
  final bool paid;
  final double margin;

  double get totalAmount => quantityKg * offeredPricePerKg;

  PurchaseOrder copyWith({
    OrderStatus? status,
    double? offeredPricePerKg,
    DateTime? pickupAt,
    DateTime? deliverAt,
    bool? paid,
  }) {
    return PurchaseOrder(
      id: id,
      buyerId: buyerId,
      buyerName: buyerName,
      farmerId: farmerId,
      farmerName: farmerName,
      cropId: cropId,
      cropName: cropName,
      quantityKg: quantityKg,
      offeredPricePerKg: offeredPricePerKg ?? this.offeredPricePerKg,
      status: status ?? this.status,
      createdAt: createdAt,
      farmerLocation: farmerLocation,
      buyerLocation: buyerLocation,
      farmerPhone: farmerPhone,
      buyerPhone: buyerPhone,
      deliveryMode: deliveryMode,
      pickupAt: pickupAt ?? this.pickupAt,
      deliverAt: deliverAt ?? this.deliverAt,
      paid: paid ?? this.paid,
      margin: margin,
    );
  }

  factory PurchaseOrder.fromMap(String id, Map<String, dynamic> m) {
    return PurchaseOrder(
      id: id,
      buyerId: m['buyerId'] as String? ?? '',
      buyerName: m['buyerName'] as String? ?? '',
      farmerId: m['farmerId'] as String? ?? '',
      farmerName: m['farmerName'] as String? ?? '',
      cropId: m['cropId'] as String? ?? '',
      cropName: m['cropName'] as String? ?? '',
      quantityKg: (m['quantityKg'] as num?)?.toDouble() ?? 0,
      offeredPricePerKg:
          (m['offeredPricePerKg'] as num?)?.toDouble() ?? 0,
      status: orderStatusFrom(m['status'] as String?),
      createdAt:
          (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      farmerLocation: m['farmerLocation'] as String? ?? '',
      buyerLocation: m['buyerLocation'] as String? ?? '',
      farmerPhone: m['farmerPhone'] as String? ?? '',
      buyerPhone: m['buyerPhone'] as String? ?? '',
      deliveryMode: deliveryModeFrom(m['deliveryMode'] as String?),
      pickupAt: (m['pickupAt'] as Timestamp?)?.toDate(),
      deliverAt: (m['deliverAt'] as Timestamp?)?.toDate(),
      paid: m['paid'] as bool? ?? false,
      margin: (m['margin'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'buyerId': buyerId,
        'buyerName': buyerName,
        'farmerId': farmerId,
        'farmerName': farmerName,
        'cropId': cropId,
        'cropName': cropName,
        'quantityKg': quantityKg,
        'offeredPricePerKg': offeredPricePerKg,
        'status': status.name,
        'createdAt': Timestamp.fromDate(createdAt),
        'farmerLocation': farmerLocation,
        'buyerLocation': buyerLocation,
        'farmerPhone': farmerPhone,
        'buyerPhone': buyerPhone,
        'deliveryMode': deliveryMode.name,
        if (pickupAt != null) 'pickupAt': Timestamp.fromDate(pickupAt!),
        if (deliverAt != null) 'deliverAt': Timestamp.fromDate(deliverAt!),
        'paid': paid,
        'margin': margin,
      };
}
