import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums/complaint_status.dart';

/// Represents a ticket, dispute, or report in the system.
class ComplaintModel {
  final String id;
  final String title;
  final String description;
  final String category;
  final String reportedBy;
  final String target;
  final ComplaintStatus status;
  final String? amount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String sourceType; // 'dispute', 'report', 'supportTicket'

  const ComplaintModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.reportedBy,
    required this.target,
    required this.status,
    this.amount,
    required this.createdAt,
    required this.updatedAt,
    required this.sourceType,
  });

  factory ComplaintModel.fromMap(
    Map<String, dynamic> map, {
    required String docId,
    required String sourceType,
  }) {
    // Handle slightly different field names from existing fallback data / raw firestore
    final dateVal = map['date'] ?? map['createdAt'];
    DateTime created = DateTime.fromMillisecondsSinceEpoch(0);
    if (dateVal is Timestamp) {
      created = dateVal.toDate();
    } else if (dateVal is String) {
      created = DateTime.tryParse(dateVal) ?? DateTime.fromMillisecondsSinceEpoch(0);
    }

    final updatedVal = map['updatedAt'] ?? map['resolvedAt'] ?? dateVal;
    DateTime updated = created;
    if (updatedVal is Timestamp) {
      updated = updatedVal.toDate();
    } else if (updatedVal is String) {
      updated = DateTime.tryParse(updatedVal) ?? created;
    }

    return ComplaintModel(
      id: docId, // Map 'id' or fallback to docId
      title: map['title'] ?? map['subject'] ?? 'Untitled Ticket',
      description: map['description'] ?? map['reason'] ?? '',
      category: map['category'] ?? map['type'] ?? 'General',
      reportedBy:
          map['reportedBy'] ?? map['userId'] ?? map['reporterId'] ?? 'Unknown',
      target:
          map['target'] ?? map['targetId'] ?? map['reportedUserId'] ?? 'N/A',
      status: ComplaintStatus.fromString(map['status'] ?? 'open'),
      amount: map['amount'],
      createdAt: created,
      updatedAt: updated,
      sourceType: sourceType,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'category': category,
      'reportedBy': reportedBy,
      'target': target,
      'status': status.name,
      if (amount != null) 'amount': amount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      // sourceType isn't typically saved into the doc as it's implied by the collection,
      // but good to have if we consolidate later.
    };
  }
}

