import 'package:cloud_firestore/cloud_firestore.dart';
import 'enums/order_status.dart';
import 'enums/payment_enums.dart';

export 'enums/order_status.dart';
export 'enums/payment_enums.dart';

class OrderItemModel {
  final String productId;
  final String name;
  final String? primaryImageUrl;
  final double price;
  final double finalPrice;
  final int quantity;
  final String condition;

  const OrderItemModel({
    required this.productId,
    required this.name,
    this.primaryImageUrl,
    required this.price,
    required this.finalPrice,
    required this.quantity,
    required this.condition,
  });

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'name': name,
      'primaryImageUrl': primaryImageUrl,
      'price': price,
      'finalPrice': finalPrice,
      'quantity': quantity,
      'condition': condition,
    };
  }

  factory OrderItemModel.fromMap(Map<String, dynamic> map) {
    return OrderItemModel(
      productId: map['productId'] ?? '',
      name: map['name'] ?? '',
      primaryImageUrl: map['primaryImageUrl'],
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      finalPrice: (map['finalPrice'] as num?)?.toDouble() ?? 0.0,
      quantity: map['quantity']?.toInt() ?? 1,
      condition: map['condition'] ?? 'New',
    );
  }
}

/// Order model: schema aligns with the Firestore `orders` create rule.
///
/// Create allowlist (hasOnlyFields):
///   id, customerId, shopId, sellerId, shopSnapshot, customerSnapshot,
///   deliveryAddress, paymentDetails, items, subtotal, deliveryFee,
///   discount, totalAmount, commissionRate, commissionAmount, sellerNet,
///   riderEarning, paymentMethod, paymentStatus, status,
///   createdAt, updatedAt, statusTimestamps, stockRestored
///
/// Fields that are set later (NOT written on create):
///   riderId, riderSnapshot, rejectionReason, rejectedAt, cancelledAt,
///   deliveredAt, paymentVerifiedAt, customerConfirmed, confirmedAt
class OrderModel {
  final String id;
  final String customerId;
  final String shopId;
  final String sellerId;

  // Immutable snapshots
  final Map<String, dynamic> shopSnapshot;
  final Map<String, dynamic> customerSnapshot;
  final Map<String, dynamic> deliveryAddress;
  final Map<String, dynamic> paymentDetails;

  final List<OrderItemModel> items;

  // Pricing (all calculated server-side by the Worker: R3-004)
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double totalAmount;

  // Financial snapshots
  final double commissionRate;
  final double commissionAmount;
  final double sellerNet;
  final double riderEarning;

  // Payment & Status
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final OrderStatus status;

  // Stock Restoration
  final bool stockRestored;

  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, DateTime> statusTimestamps;

  // ── Fields set after creation (never on initial create) ──
  final String? riderId;
  final Map<String, dynamic> riderSnapshot;
  final String? rejectionReason;

  String get orderNumber => id.length >= 8 ? id.substring(0, 8).toUpperCase() : id;

  const OrderModel({
    required this.id,
    required this.customerId,
    required this.shopId,
    required this.sellerId,
    required this.shopSnapshot,
    required this.customerSnapshot,
    required this.deliveryAddress,
    this.paymentDetails = const {},
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.totalAmount,
    required this.commissionRate,
    required this.commissionAmount,
    required this.sellerNet,
    required this.riderEarning,
    required this.paymentMethod,
    this.paymentStatus = PaymentStatus.unpaid,
    this.status = OrderStatus.placed,
    this.stockRestored = false,
    required this.createdAt,
    required this.updatedAt,
    required this.statusTimestamps,
    this.riderId,
    this.riderSnapshot = const {},
    this.rejectionReason,
  });

  /// Serializes the order to match the Firestore create allowlist exactly.
  /// Does NOT include post-creation fields (riderId, riderSnapshot, rejectionReason, etc.)
  /// because those cause create to be denied by the rule.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerId': customerId,
      'shopId': shopId,
      'sellerId': sellerId,
      'shopSnapshot': shopSnapshot,
      'customerSnapshot': customerSnapshot,
      'deliveryAddress': deliveryAddress,
      'paymentDetails': paymentDetails,
      'items': items.map((x) => x.toMap()).toList(),
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'discount': discount,
      'totalAmount': totalAmount,
      'commissionRate': commissionRate,
      'commissionAmount': commissionAmount,
      'sellerNet': sellerNet,
      'riderEarning': riderEarning,
      'paymentMethod': paymentMethod.name,
      'paymentStatus': paymentStatus.name,
      'status': status.name,
      'stockRestored': stockRestored,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
      'statusTimestamps': statusTimestamps.map(
        (k, v) => MapEntry(k, Timestamp.fromDate(v)),
      ),
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    final Map<String, dynamic> rawTimestamps = Map<String, dynamic>.from(
      map['statusTimestamps'] as Map? ?? {},
    );
    final parsedTimestamps = <String, DateTime>{};
    rawTimestamps.forEach((key, value) {
      if (value is Timestamp) {
        parsedTimestamps[key] = value.toDate();
      }
    });

    return OrderModel(
      id: docId ?? map['id'] as String? ?? '',
      customerId: map['customerId'] as String? ?? '',
      shopId: map['shopId'] as String? ?? '',
      sellerId: map['sellerId'] as String? ?? '',
      shopSnapshot: Map<String, dynamic>.from(
        map['shopSnapshot'] as Map? ?? {},
      ),
      customerSnapshot: Map<String, dynamic>.from(
        map['customerSnapshot'] as Map? ?? {},
      ),
      deliveryAddress: Map<String, dynamic>.from(
        map['deliveryAddress'] as Map? ?? {},
      ),
      paymentDetails: Map<String, dynamic>.from(
        map['paymentDetails'] as Map? ?? {},
      ),
      items: List<OrderItemModel>.from(
        (map['items'] as List<dynamic>? ?? []).map<OrderItemModel>(
          (x) => OrderItemModel.fromMap(x as Map<String, dynamic>),
        ),
      ),
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      deliveryFee: (map['deliveryFee'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0.0,
      commissionRate: (map['commissionRate'] as num?)?.toDouble() ?? 5.0,
      commissionAmount: (map['commissionAmount'] as num?)?.toDouble() ?? 0.0,
      sellerNet: (map['sellerNet'] as num?)?.toDouble() ?? 0.0,
      riderEarning: (map['riderEarning'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: PaymentMethod.fromString(
        map['paymentMethod'] as String? ?? 'cod',
      ),
      paymentStatus: PaymentStatus.fromString(
        map['paymentStatus'] as String? ?? 'unpaid',
      ),
      status: OrderStatus.fromString(map['status'] as String? ?? 'placed'),
      stockRestored: map['stockRestored'] as bool? ?? false,
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
      statusTimestamps: parsedTimestamps,
      riderId: map['riderId'] as String?,
      riderSnapshot: Map<String, dynamic>.from(
        map['riderSnapshot'] as Map? ?? {},
      ),
      rejectionReason: map['rejectionReason'] as String?,
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
