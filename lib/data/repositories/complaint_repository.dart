import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/firestore_paths.dart';
import '../../core/utils/result.dart';
import '../models/complaint_model.dart';
import '../models/enums/complaint_status.dart';

final complaintRepositoryProvider = Provider<ComplaintRepository>((ref) {
  return ComplaintRepository(firestore: FirebaseFirestore.instance);
});

class ComplaintRepository {
  final FirebaseFirestore _firestore;

  ComplaintRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  Stream<List<ComplaintModel>> streamSupportTickets() {
    return _firestore
        .collection(FirestorePaths.supportTickets)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map(
                    (doc) => ComplaintModel.fromMap(
                      doc.data(),
                      docId: doc.id,
                      sourceType: 'supportTicket',
                    ),
                  )
                  .toList()
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
  }

  Stream<List<ComplaintModel>> streamReports() {
    return _firestore
        .collection(FirestorePaths.reports)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map(
                    (doc) => ComplaintModel.fromMap(
                      doc.data(),
                      docId: doc.id,
                      sourceType: 'report',
                    ),
                  )
                  .toList()
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
  }

  Future<Result<void>> updateStatus({
    required String id,
    required String sourceType,
    required ComplaintStatus status,
  }) async {
    try {
      String collection;
      if (sourceType == 'supportTicket') {
        collection = FirestorePaths.supportTickets;
      } else {
        collection = FirestorePaths.reports;
      }

      final data = {
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (status == ComplaintStatus.resolved) {
        data['resolvedAt'] = FieldValue.serverTimestamp();
      }

      await _firestore.collection(collection).doc(id).update(data);
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to update status: $e');
    }
  }

  Future<Result<void>> assignToAdmin({
    required String id,
    required String sourceType,
    required String adminId,
  }) async {
    try {
      String collection;
      if (sourceType == 'supportTicket') {
        collection = FirestorePaths.supportTickets;
      } else {
        collection = FirestorePaths.reports;
      }

      await _firestore.collection(collection).doc(id).update({
        'assignedTo': adminId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to assign admin: $e');
    }
  }
}
