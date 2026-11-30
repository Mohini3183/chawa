import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType {
  earning, // Money earned from a completed order
  withdrawal, // Money withdrawn to a real bank/mobile account
  refund, // Money deducted due to a refund
}

enum TransactionStatus {
  pending, // e.g., withdrawal request sent to admin
  completed, // Funds cleared or withdrawal approved
  rejected, // Withdrawal denied by admin
}

class TransactionModel {
  final String id;
  final String walletId; // Refers to the user (seller/rider)
  final double amount;
  final TransactionType type;
  final TransactionStatus status;
  final String description; // e.g., "Order #12345 Earning"
  final String? relatedOrderId;
  final DateTime createdAt;

  TransactionModel({
    required this.id,
    required this.walletId,
    required this.amount,
    required this.type,
    required this.status,
    required this.description,
    this.relatedOrderId,
    required this.createdAt,
  });

  factory TransactionModel.fromMap(Map<String, dynamic> map, String documentId) {
    return TransactionModel(
      id: documentId,
      walletId: map['walletId'] ?? '',
      amount: (map['amount'] ?? 0.0).toDouble(),
      type: TransactionType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => TransactionType.earning,
      ),
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => TransactionStatus.pending,
      ),
      description: map['description'] ?? '',
      relatedOrderId: map['relatedOrderId'],
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'walletId': walletId,
      'amount': amount,
      'type': type.name,
      'status': status.name,
      'description': description,
      'relatedOrderId': relatedOrderId,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
