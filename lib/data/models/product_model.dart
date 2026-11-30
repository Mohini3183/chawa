import 'package:cloud_firestore/cloud_firestore.dart';
import 'enums/shop_status.dart';

/// Product model: `products/{productId}`
class ProductModel {
  final String id;
  final String sellerUid;
  final String shopId;
  final String name;
  final String nameLower;
  final List<String> searchTokens;
  final String categoryId;
  final String? subcategoryId;
  final String description;
  final String condition;
  final double price;
  final String? discountType;
  final double? discountValue;
  final double finalPrice;
  final int stockQuantity;
  final int lowStockThreshold;
  final List<String> imageAssetIds;
  final String? primaryImageUrl;
  final String? videoUrl;
  final String? deliveryInfo;
  final ProductStatus status;
  final bool isPublic;
  final double ratingAverage;
  final int ratingCount;
  final int salesCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProductModel({
    required this.id,
    required this.sellerUid,
    required this.shopId,
    required this.name,
    required this.nameLower,
    this.searchTokens = const [],
    required this.categoryId,
    this.subcategoryId,
    this.description = '',
    this.condition = 'New',
    required this.price,
    this.discountType,
    this.discountValue,
    required this.finalPrice,
    this.stockQuantity = 0,
    this.lowStockThreshold = 5,
    this.imageAssetIds = const [],
    this.primaryImageUrl,
    this.videoUrl,
    this.deliveryInfo,
    this.status = ProductStatus.draft,
    this.isPublic = false,
    this.ratingAverage = 0.0,
    this.ratingCount = 0,
    this.salesCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isActive => status == ProductStatus.active;
  bool get isInStock => stockQuantity > 0;
  bool get isLowStock =>
      stockQuantity > 0 && stockQuantity <= lowStockThreshold;
  bool get isOutOfStock => stockQuantity <= 0;
  bool get hasDiscount =>
      (discountValue != null && discountValue! > 0) ||
      (finalPrice > 0 && finalPrice < price);
  int get discountPercentage {
    if (!hasDiscount) return 0;
    if (price <= 0) return 0;
    return ((1 - finalPrice / price) * 100).round().clamp(0, 100);
  }

  factory ProductModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return ProductModel(
      id: docId ?? map['id'] as String? ?? '',
      sellerUid: map['sellerUid'] as String? ?? '',
      shopId: map['shopId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      nameLower: map['nameLower'] as String? ?? '',
      searchTokens:
          (map['searchTokens'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      categoryId: map['categoryId'] as String? ?? '',
      subcategoryId: map['subcategoryId'] as String?,
      description: map['description'] as String? ?? '',
      condition: map['condition'] as String? ?? 'New',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      discountType: map['discountType'] as String?,
      discountValue: (map['discountValue'] as num?)?.toDouble(),
      finalPrice: (map['finalPrice'] as num?)?.toDouble() ?? 0.0,
      stockQuantity: map['stockQuantity'] as int? ?? 0,
      lowStockThreshold: map['lowStockThreshold'] as int? ?? 5,
      imageAssetIds:
          (map['imageAssetIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      primaryImageUrl: (map['primaryImageUrl'] as String?)?.trim().isNotEmpty == true
          ? (map['primaryImageUrl'] as String).trim()
          : ((map['imageAssetIds'] as List<dynamic>?)
                  ?.where((e) => e != null && e.toString().trim().isNotEmpty)
                  .map((e) => e.toString().trim())
                  .firstOrNull),
      videoUrl: map['videoUrl'] as String?,
      deliveryInfo: map['deliveryInfo'] as String?,
      status: ProductStatus.fromString(map['status'] as String? ?? 'draft'),
      isPublic: map['isPublic'] as bool? ?? false,
      ratingAverage: (map['ratingAverage'] as num?)?.toDouble() ?? 0.0,
      ratingCount: map['ratingCount'] as int? ?? 0,
      salesCount: map['salesCount'] as int? ?? 0,
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sellerUid': sellerUid,
      'shopId': shopId,
      'name': name,
      'nameLower': nameLower,
      'searchTokens': searchTokens,
      'categoryId': categoryId,
      'subcategoryId': subcategoryId,
      'description': description,
      'condition': condition,
      'price': price,
      'discountType': discountType,
      'discountValue': discountValue,
      'finalPrice': finalPrice,
      'stockQuantity': stockQuantity,
      'lowStockThreshold': lowStockThreshold,
      'imageAssetIds': imageAssetIds,
      'primaryImageUrl': primaryImageUrl,
      'deliveryInfo': deliveryInfo,
      'status': status.name,
      'isPublic': isPublic,
      'ratingAverage': ratingAverage,
      'ratingCount': ratingCount,
      'salesCount': salesCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Immutable snapshot for order items.
  Map<String, dynamic> toOrderItemSnapshot({required int quantity}) {
    return {
      'productId': id,
      'name': name,
      'primaryImageUrl': primaryImageUrl,
      'price': price,
      'finalPrice': finalPrice,
      'quantity': quantity,
      'condition': condition,
    };
  }

  ProductModel copyWith({
    String? id,
    String? sellerUid,
    String? shopId,
    String? name,
    String? nameLower,
    List<String>? searchTokens,
    String? categoryId,
    String? subcategoryId,
    String? description,
    String? condition,
    double? price,
    String? discountType,
    double? discountValue,
    double? finalPrice,
    int? stockQuantity,
    int? lowStockThreshold,
    List<String>? imageAssetIds,
    String? primaryImageUrl,
    String? videoUrl,
    String? deliveryInfo,
    ProductStatus? status,
    bool? isPublic,
    double? ratingAverage,
    int? ratingCount,
    int? salesCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      sellerUid: sellerUid ?? this.sellerUid,
      shopId: shopId ?? this.shopId,
      name: name ?? this.name,
      nameLower: nameLower ?? this.nameLower,
      searchTokens: searchTokens ?? this.searchTokens,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      description: description ?? this.description,
      condition: condition ?? this.condition,
      price: price ?? this.price,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      finalPrice: finalPrice ?? this.finalPrice,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      imageAssetIds: imageAssetIds ?? this.imageAssetIds,
      primaryImageUrl: primaryImageUrl ?? this.primaryImageUrl,
      videoUrl: videoUrl ?? this.videoUrl,
      deliveryInfo: deliveryInfo ?? this.deliveryInfo,
      status: status ?? this.status,
      isPublic: isPublic ?? this.isPublic,
      ratingAverage: ratingAverage ?? this.ratingAverage,
      ratingCount: ratingCount ?? this.ratingCount,
      salesCount: salesCount ?? this.salesCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}

