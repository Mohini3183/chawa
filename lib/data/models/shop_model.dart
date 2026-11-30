import 'package:cloud_firestore/cloud_firestore.dart';
import 'enums/shop_status.dart';

/// Shop profile model: `shops/{shopId}`
class ShopModel {
  final String id;
  final String ownerUid;
  final String name;
  final String nameLower;
  final String? logoUrl;
  final String? coverUrl;
  final String description;
  final String facebookPageUrl;
  final String? websiteUrl;
  final String publicPhone;
  final Map<String, dynamic> address;
  final GeoPoint? location;
  final Map<String, dynamic>? workingHours;
  final bool isOpen;
  final String verificationStatus;
  final DateTime? verifiedAt;
  final ShopStatus status;
  final double ratingAverage;
  final int ratingCount;
  final int followerCount;
  final List<String> searchTokens;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ShopModel({
    required this.id,
    required this.ownerUid,
    required this.name,
    required this.nameLower,
    this.logoUrl,
    this.coverUrl,
    this.description = '',
    this.facebookPageUrl = '',
    this.websiteUrl,
    this.publicPhone = '',
    this.address = const {},
    this.location,
    this.workingHours,
    this.isOpen = true,
    this.verificationStatus = 'approved',
    this.verifiedAt,
    this.status = ShopStatus.draft,
    this.ratingAverage = 0.0,
    this.ratingCount = 0,
    this.followerCount = 0,
    this.searchTokens = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isActive => status == ShopStatus.active;
  bool get isVerified =>
      verificationStatus == 'approved' ||
      verificationStatus == 'verified' ||
      verificationStatus == 'active' ||
      status == ShopStatus.active;
  bool get canAcceptOrders => isActive && isOpen;

  String get shortAddress {
    final area = address['area']?.toString() ?? '';
    final district = address['district']?.toString() ?? '';
    if (area.isNotEmpty || district.isNotEmpty) {
      if (area.isEmpty) return district;
      if (district.isEmpty) return area;
      return '$area, $district';
    }
    return address['fullAddress']?.toString() ??
        address['street']?.toString() ??
        '';
  }

  factory ShopModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    final rawName = (map['name'] as String?)?.trim();
    final rawShopName = (map['shopName'] as String?)?.trim();
    final rawStoreName = (map['storeName'] as String?)?.trim();
    final rawTitle = (map['title'] as String?)?.trim();
    final rawSellerName = (map['sellerName'] as String?)?.trim();
    final rawFullName = (map['fullName'] as String?)?.trim();

    final resolvedName = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : ((rawShopName != null && rawShopName.isNotEmpty)
              ? rawShopName
              : ((rawStoreName != null && rawStoreName.isNotEmpty)
                    ? rawStoreName
                    : ((rawTitle != null && rawTitle.isNotEmpty)
                          ? rawTitle
                          : ((rawSellerName != null && rawSellerName.isNotEmpty)
                                ? rawSellerName
                                : ((rawFullName != null &&
                                          rawFullName.isNotEmpty)
                                      ? rawFullName
                                      : 'Chawa Verified Store')))));

    return ShopModel(
      id: docId ?? map['id'] as String? ?? '',
      ownerUid: map['ownerUid'] as String? ?? '',
      name: resolvedName,
      nameLower: map['nameLower'] as String? ?? resolvedName.toLowerCase(),
      logoUrl: map['logoUrl'] as String?,
      coverUrl: map['coverUrl'] as String?,
      description:
          map['description'] as String? ??
          'Verified Seller on Chawa Marketplace.',
      facebookPageUrl: map['facebookPageUrl'] as String? ?? '',
      websiteUrl: map['websiteUrl'] as String?,
      publicPhone: map['publicPhone'] as String? ?? '',
      address: map['address'] is Map
          ? Map<String, dynamic>.from(map['address'] as Map)
          : (map['address'] is String && (map['address'] as String).isNotEmpty
                ? {'fullAddress': map['address'], 'street': map['address']}
                : <String, dynamic>{}),
      location: map['location'] as GeoPoint?,
      workingHours: map['workingHours'] != null
          ? Map<String, dynamic>.from(map['workingHours'] as Map)
          : null,
      isOpen: map['isOpen'] as bool? ?? true,
      verificationStatus: map['verificationStatus'] as String? ?? 'approved',
      verifiedAt: map['verifiedAt'] != null
          ? _parseTimestamp(map['verifiedAt'])
          : null,
      status: ShopStatus.fromString(map['status'] as String? ?? 'active'),
      ratingAverage: (map['ratingAverage'] as num?)?.toDouble() ?? 0.0,
      ratingCount: map['ratingCount'] as int? ?? 0,
      followerCount: map['followerCount'] as int? ?? 0,
      searchTokens:
          (map['searchTokens'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerUid': ownerUid,
      'name': name,
      'nameLower': nameLower,
      'logoUrl': logoUrl,
      'coverUrl': coverUrl,
      'description': description,
      'facebookPageUrl': facebookPageUrl,
      'websiteUrl': websiteUrl,
      'publicPhone': publicPhone,
      'address': address,
      'location': location,
      'workingHours': workingHours,
      'isOpen': isOpen,
      'verificationStatus': verificationStatus,
      'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
      'status': status.name,
      'ratingAverage': ratingAverage,
      'ratingCount': ratingCount,
      'followerCount': followerCount,
      'searchTokens': searchTokens,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Snapshot for embedding in orders.
  Map<String, dynamic> toSnapshotMap() {
    return {
      'shopId': id,
      'ownerUid': ownerUid,
      'name': name,
      'logoUrl': logoUrl,
      'publicPhone': publicPhone,
      'address': address,
    };
  }

  ShopModel copyWith({
    String? id,
    String? ownerUid,
    String? name,
    String? nameLower,
    String? logoUrl,
    String? coverUrl,
    String? description,
    String? facebookPageUrl,
    String? websiteUrl,
    String? publicPhone,
    Map<String, dynamic>? address,
    GeoPoint? location,
    Map<String, dynamic>? workingHours,
    bool? isOpen,
    String? verificationStatus,
    DateTime? verifiedAt,
    ShopStatus? status,
    double? ratingAverage,
    int? ratingCount,
    int? followerCount,
    List<String>? searchTokens,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ShopModel(
      id: id ?? this.id,
      ownerUid: ownerUid ?? this.ownerUid,
      name: name ?? this.name,
      nameLower: nameLower ?? this.nameLower,
      logoUrl: logoUrl ?? this.logoUrl,
      coverUrl: coverUrl ?? this.coverUrl,
      description: description ?? this.description,
      facebookPageUrl: facebookPageUrl ?? this.facebookPageUrl,
      websiteUrl: websiteUrl ?? this.websiteUrl,
      publicPhone: publicPhone ?? this.publicPhone,
      address: address ?? this.address,
      location: location ?? this.location,
      workingHours: workingHours ?? this.workingHours,
      isOpen: isOpen ?? this.isOpen,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      status: status ?? this.status,
      ratingAverage: ratingAverage ?? this.ratingAverage,
      ratingCount: ratingCount ?? this.ratingCount,
      followerCount: followerCount ?? this.followerCount,
      searchTokens: searchTokens ?? this.searchTokens,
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

