import 'package:cloud_firestore/cloud_firestore.dart';

/// Canonical delivery-request schema: R3-006.
///
/// A delivery request is created atomically when an order transitions to
/// `readyForPickup`.  Riders see the open requests in the marketplace.
///
/// Schema aligns exactly with Firestore rules:
///   allow create: if ... hasOnlyFields(['orderId','sellerId','shopId','status',
///                          'createdAt','updatedAt','pickupAddress','deliveryAddress'])
///                    && hasRequiredFields(['orderId','sellerId','shopId','status',
///                          'createdAt','updatedAt'])
///
/// Privacy design:
///   - `pickupAddress` and `deliveryAddress` contain only a coarse `area` key
///     in the open marketplace.  Full address is on the linked order document,
///     readable only by the assigned rider.
class DeliveryRequestModel {
  /// Matches the Firestore document ID for this request (same as the orderId).
  final String orderId;

  /// Seller who owns the order (matches orders.sellerId).
  final String sellerId;

  /// Shop the order belongs to.
  final String shopId;

  /// Lifecycle: 'open' → 'assigned' → (terminal via order)
  final String status;

  /// Coarse pickup area shown to riders before assignment.
  final Map<String, dynamic> pickupAddress;

  /// Coarse drop area shown to riders before assignment.
  final Map<String, dynamic> deliveryAddress;

  /// Rider who accepted this request (null until assigned).
  final String? riderId;

  final DateTime createdAt;
  final DateTime? updatedAt;

  const DeliveryRequestModel({
    required this.orderId,
    required this.sellerId,
    required this.shopId,
    required this.status,
    required this.pickupAddress,
    required this.deliveryAddress,
    this.riderId,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'orderId': orderId,
      'sellerId': sellerId,
      'shopId': shopId,
      'status': status,
      'pickupAddress': pickupAddress,
      'deliveryAddress': deliveryAddress,
      if (riderId != null) 'riderId': riderId,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  factory DeliveryRequestModel.fromMap(
    Map<String, dynamic> map, {
    String? docId,
  }) {
    return DeliveryRequestModel(
      orderId: map['orderId'] as String? ?? docId ?? '',
      sellerId: map['sellerId'] as String? ?? '',
      shopId: map['shopId'] as String? ?? '',
      status: map['status'] as String? ?? 'open',
      pickupAddress: Map<String, dynamic>.from(
        map['pickupAddress'] as Map? ?? {},
      ),
      deliveryAddress: Map<String, dynamic>.from(
        map['deliveryAddress'] as Map? ?? {},
      ),
      riderId: map['riderId'] as String?,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Convenience getter: display label for the pickup area.
  String get pickupAreaLabel =>
      pickupAddress['area'] as String? ?? pickupAddress['city'] as String? ?? 'Store';

  /// Convenience getter: display label for the drop-off area.
  String get dropAreaLabel =>
      deliveryAddress['area'] as String? ?? deliveryAddress['city'] as String? ?? 'Customer';
}
