import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewModel {
  final String id;
  final String orderId;
  final String productId;
  final String customerId;
  final String shopId;
  final String? riderId;
  final Map<String, dynamic> customerSnapshot;
  final int rating;
  final String? comment;
  final String status;
  final DateTime createdAt;

  const ReviewModel({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.customerId,
    required this.shopId,
    this.riderId,
    this.customerSnapshot = const {},
    required this.rating,
    this.comment,
    this.status = 'visible',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'orderId': orderId,
      'productId': productId,
      'customerId': customerId,
      'shopId': shopId,
      'riderId': riderId,
      'customerSnapshot': customerSnapshot,
      'rating': rating,
      'comment': comment,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ReviewModel.fromMap(
    Map<String, dynamic> map, {
    required String docId,
  }) {
    return ReviewModel(
      id: docId,
      orderId: map['orderId'] as String? ?? '',
      productId: map['productId'] as String? ?? '',
      customerId: map['customerId'] as String? ?? '',
      shopId: map['shopId'] as String? ?? '',
      riderId: map['riderId'] as String?,
      customerSnapshot: Map<String, dynamic>.from(
        map['customerSnapshot'] as Map? ?? {},
      ),
      rating: (map['rating'] as num?)?.toInt() ?? 5,
      comment: map['comment'] as String?,
      status: map['status'] as String? ?? 'visible',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : (map['createdAt'] is DateTime
              ? map['createdAt'] as DateTime
              : (map['createdAt'] is String
                  ? (DateTime.tryParse(map['createdAt'] as String) ?? DateTime.now())
                  : DateTime.now())),
    );
  }
}

