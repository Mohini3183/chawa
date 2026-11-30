import 'package:cloud_firestore/cloud_firestore.dart';
import 'enums/verification_status.dart';

class SellerVerificationModel {
  final String uid; // The user's UID
  final String shopName;
  final String shopAddress;
  final String nidNumber;
  final String nidFrontImageUrl;
  final String nidBackImageUrl;
  final VerificationStatus status;
  final String? rejectionReason;
  final DateTime submittedAt;
  final DateTime updatedAt;

  const SellerVerificationModel({
    required this.uid,
    required this.shopName,
    required this.shopAddress,
    required this.nidNumber,
    required this.nidFrontImageUrl,
    required this.nidBackImageUrl,
    this.status = VerificationStatus.submitted,
    this.rejectionReason,
    required this.submittedAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'shopName': shopName,
      'shopAddress': shopAddress,
      'nidNumber': nidNumber,
      'nidFrontImageUrl': nidFrontImageUrl,
      'nidBackImageUrl': nidBackImageUrl,
      'status': status.name,
      'rejectionReason': rejectionReason,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory SellerVerificationModel.fromMap(
    Map<String, dynamic> map, {
    String? docId,
  }) {
    return SellerVerificationModel(
      uid: docId ?? map['uid'] as String? ?? '',
      shopName: map['shopName'] as String? ?? '',
      shopAddress: map['shopAddress'] as String? ?? '',
      nidNumber: map['nidNumber'] as String? ?? '',
      nidFrontImageUrl: map['nidFrontImageUrl'] as String? ?? '',
      nidBackImageUrl: map['nidBackImageUrl'] as String? ?? '',
      status: VerificationStatus.fromString(
        map['status'] as String? ?? 'submitted',
      ),
      rejectionReason: map['rejectionReason'] as String?,
      submittedAt: _parseTimestamp(map['submittedAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}

