import 'package:cloud_firestore/cloud_firestore.dart';

class WalletModel {
  final String userId;
  final String userRole; // 'seller' or 'rider'
  final double availableBalance;
  final double pendingClearance;
  final double totalEarned;
  final DateTime updatedAt;

  WalletModel({
    required this.userId,
    required this.userRole,
    required this.availableBalance,
    required this.pendingClearance,
    required this.totalEarned,
    required this.updatedAt,
  });

  factory WalletModel.fromMap(Map<String, dynamic> map, String documentId) {
    return WalletModel(
      userId: documentId,
      userRole: map['userRole'] ?? '',
      availableBalance: (map['availableBalance'] ?? 0.0).toDouble(),
      pendingClearance: (map['pendingClearance'] ?? 0.0).toDouble(),
      totalEarned: (map['totalEarned'] ?? 0.0).toDouble(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userRole': userRole,
      'availableBalance': availableBalance,
      'pendingClearance': pendingClearance,
      'totalEarned': totalEarned,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Helper to create a zero-balance wallet for a new user
  factory WalletModel.empty(String userId, String userRole) {
    return WalletModel(
      userId: userId,
      userRole: userRole,
      availableBalance: 0.0,
      pendingClearance: 0.0,
      totalEarned: 0.0,
      updatedAt: DateTime.now(),
    );
  }
}
