import 'package:cloud_firestore/cloud_firestore.dart';
import 'enums/verification_status.dart';

class RiderProfileModel {
  final String uid;
  final String fullName;
  final String phone;
  final String nidNumber;
  final String nidFrontImageUrl;
  final String nidBackImageUrl;
  final String vehicleType;
  final String? vehicleRegistration;
  final String workingZone;
  final String emergencyContact;
  final VerificationStatus status;
  final String? rejectionReason;
  final double rating;
  final int ratingCount;
  final int completedDeliveries;
  final DateTime createdAt;
  final DateTime updatedAt;

  const RiderProfileModel({
    required this.uid,
    required this.fullName,
    required this.phone,
    required this.nidNumber,
    required this.nidFrontImageUrl,
    required this.nidBackImageUrl,
    required this.vehicleType,
    this.vehicleRegistration,
    required this.workingZone,
    required this.emergencyContact,
    this.status = VerificationStatus.submitted,
    this.rejectionReason,
    this.rating = 5.0,
    this.ratingCount = 0,
    this.completedDeliveries = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'phone': phone,
      'nidNumber': nidNumber,
      'nidFrontImageUrl': nidFrontImageUrl,
      'nidBackImageUrl': nidBackImageUrl,
      'vehicleType': vehicleType,
      'vehicleRegistration': vehicleRegistration,
      'workingZone': workingZone,
      'emergencyContact': emergencyContact,
      'status': status.name,
      'rejectionReason': rejectionReason,
      'rating': rating,
      'ratingCount': ratingCount,
      'completedDeliveries': completedDeliveries,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory RiderProfileModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return RiderProfileModel(
      uid: docId ?? map['uid'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      nidNumber: map['nidNumber'] as String? ?? '',
      nidFrontImageUrl: map['nidFrontImageUrl'] as String? ?? '',
      nidBackImageUrl: map['nidBackImageUrl'] as String? ?? '',
      vehicleType: map['vehicleType'] as String? ?? '',
      vehicleRegistration: map['vehicleRegistration'] as String?,
      workingZone: map['workingZone'] as String? ?? '',
      emergencyContact: map['emergencyContact'] as String? ?? '',
      status: VerificationStatus.fromString(map['status'] as String? ?? 'submitted'),
      rejectionReason: map['rejectionReason'] as String?,
      rating: (map['rating'] as num?)?.toDouble() ?? 5.0,
      ratingCount: (map['ratingCount'] as num?)?.toInt() ?? 0,
      completedDeliveries: (map['completedDeliveries'] as num?)?.toInt() ?? 0,
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
