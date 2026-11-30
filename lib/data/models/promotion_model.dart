import 'package:cloud_firestore/cloud_firestore.dart';

enum PromotionStatus { active, draft, scheduled, archived }

class PromotionModel {
  final String id;
  final String title;
  final String subtitle;
  final String targetRole; // 'customer' or 'seller'
  final PromotionStatus status;
  final List<String> colors; // hex colors for gradient
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? startDate;
  final DateTime? endDate;
  final Map<String, dynamic>
      metadata; // Extra data like couponCode, discountAmount, isScratchReward, isStoryHighlight
  final String ownerId; // UID of admin or seller
  final String ownerType; // 'platform' or 'seller'

  const PromotionModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.targetRole,
    required this.status,
    required this.colors,
    required this.createdAt,
    required this.updatedAt,
    required this.ownerId,
    required this.ownerType,
    this.startDate,
    this.endDate,
    this.metadata = const {},
  });

  /// Coupon code configured by Admin or Seller (e.g., 'CHAWA10', 'EID50').
  String? get couponCode {
    final raw = metadata['couponCode']?.toString().trim().toUpperCase();
    return (raw != null && raw.isNotEmpty) ? raw : null;
  }

  /// Discount amount (either flat BDT ৳ or percentage %).
  double get discountAmount =>
      (metadata['discountAmount'] as num?)?.toDouble() ?? 0.0;

  /// 'fixed' (BDT ৳) or 'percent' (%).
  String get discountType =>
      (metadata['discountType'] as String?) ?? 'fixed';

  /// Whether this promotion can be won via post-order Customer Scratch Cards.
  bool get isScratchReward => metadata['isScratchReward'] == true;

  /// Whether this promotion is featured in the Customer Home Story Highlights.
  bool get isStoryHighlight => metadata['isStoryHighlight'] == true;

  /// Computes the BDT ৳ discount for a given cart subtotal.
  double computeDiscountFor(double subtotal) {
    if (subtotal <= 0 || discountAmount <= 0) return 0.0;
    if (discountType == 'percent') {
      return (subtotal * (discountAmount / 100.0)).clamp(0.0, subtotal);
    }
    return discountAmount.clamp(0.0, subtotal);
  }

  factory PromotionModel.fromMap(
    Map<String, dynamic> map, {
    required String docId,
  }) {
    final created = map['createdAt'] is Timestamp
        ? (map['createdAt'] as Timestamp).toDate()
        : DateTime.fromMillisecondsSinceEpoch(0);
    final updated = map['updatedAt'] is Timestamp
        ? (map['updatedAt'] as Timestamp).toDate()
        : DateTime.fromMillisecondsSinceEpoch(0);

    return PromotionModel(
      id: docId,
      title: map['title'] ?? 'Untitled',
      subtitle: map['subtitle'] ?? '',
      targetRole: map['targetRole'] ?? 'customer',
      status: PromotionStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => PromotionStatus.draft,
      ),
      colors: List<String>.from(map['colors'] ?? ['#2563EB', '#3B82F6']),
      createdAt: created,
      updatedAt: updated,
      startDate: map['startDate'] != null
          ? (map['startDate'] is Timestamp
                ? (map['startDate'] as Timestamp).toDate()
                : DateTime.tryParse(map['startDate']))
          : null,
      endDate: map['endDate'] != null
          ? (map['endDate'] is Timestamp
                ? (map['endDate'] as Timestamp).toDate()
                : DateTime.tryParse(map['endDate']))
          : null,
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
      ownerId: map['ownerId'] ?? 'system',
      ownerType: map['ownerType'] ?? 'platform',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'subtitle': subtitle,
      'targetRole': targetRole,
      'status': status.name,
      'colors': colors,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'startDate': startDate != null ? Timestamp.fromDate(startDate!) : null,
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'metadata': metadata,
      'ownerId': ownerId,
      'ownerType': ownerType,
    };
  }
}
