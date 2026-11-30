import 'package:cloud_firestore/cloud_firestore.dart';

/// Delivery address model: `users/{uid}/addresses/{addressId}`
class AddressModel {
  final String id;
  final String label; // Home, Office, Other
  final String recipientName;
  final String mobileNumber;
  final String division;
  final String district;
  final String area; // thana
  final String streetAddress;
  final String? landmark;
  final double? latitude;
  final double? longitude;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AddressModel({
    required this.id,
    required this.label,
    required this.recipientName,
    required this.mobileNumber,
    required this.division,
    required this.district,
    required this.area,
    required this.streetAddress,
    this.landmark,
    this.latitude,
    this.longitude,
    this.isDefault = false,
    required this.createdAt,
    required this.updatedAt,
  });

  String get shortAddress => '$area, $district';
  String get fullAddress => '$streetAddress, $area, $district, $division';

  bool get hasCoordinates => latitude != null && longitude != null;

  factory AddressModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return AddressModel(
      id: docId ?? map['id'] as String? ?? '',
      label: map['label'] as String? ?? 'Home',
      recipientName: map['recipientName'] as String? ?? '',
      mobileNumber: map['mobileNumber'] as String? ?? '',
      division: map['division'] as String? ?? '',
      district: map['district'] as String? ?? '',
      area: map['area'] as String? ?? '',
      streetAddress: map['streetAddress'] as String? ?? '',
      landmark: map['landmark'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      isDefault: map['isDefault'] as bool? ?? false,
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'label': label,
      'recipientName': recipientName,
      'mobileNumber': mobileNumber,
      'division': division,
      'district': district,
      'area': area,
      'streetAddress': streetAddress,
      'landmark': landmark,
      'latitude': latitude,
      'longitude': longitude,
      'isDefault': isDefault,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// For embedding in order snapshots: flat map without timestamps.
  Map<String, dynamic> toSnapshotMap() {
    return {
      'label': label,
      'recipientName': recipientName,
      'mobileNumber': mobileNumber,
      'division': division,
      'district': district,
      'area': area,
      'streetAddress': streetAddress,
      'landmark': landmark,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  AddressModel copyWith({
    String? id,
    String? label,
    String? recipientName,
    String? mobileNumber,
    String? division,
    String? district,
    String? area,
    String? streetAddress,
    String? landmark,
    double? latitude,
    double? longitude,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AddressModel(
      id: id ?? this.id,
      label: label ?? this.label,
      recipientName: recipientName ?? this.recipientName,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      division: division ?? this.division,
      district: district ?? this.district,
      area: area ?? this.area,
      streetAddress: streetAddress ?? this.streetAddress,
      landmark: landmark ?? this.landmark,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isDefault: isDefault ?? this.isDefault,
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

