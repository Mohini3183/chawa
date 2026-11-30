import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/firestore_paths.dart';
import '../../core/utils/result.dart';
import '../../core/utils/search_token_utils.dart';
import '../models/seller_verification_model.dart';
import '../models/enums/verification_status.dart';

final sellerRepositoryProvider = Provider<SellerRepository>((ref) {
  return SellerRepository(firestore: FirebaseFirestore.instance);
});

class SellerRepository {
  final FirebaseFirestore _firestore;

  SellerRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  Future<Result<void>> submitVerification(SellerVerificationModel model) async {
    try {
      final verificationRef = _firestore
          .collection(FirestorePaths.sellerApplications)
          .doc(model.uid);
      final shopRef = _firestore
          .collection(FirestorePaths.shops)
          .doc(model.uid);

      await _firestore.runTransaction((transaction) async {
        final existingApp = await transaction.get(verificationRef);
        final existingShop = await transaction.get(shopRef);

        if (!existingApp.exists) {
          // First submission
          final data = model.toMap();
          data.remove('approvedAt');
          data.remove('rejectedAt');
          data.remove('reviewedAt');
          data.remove('adminComments');
          data.remove('rejectionReason');
          data.remove('groundVerificationScheduledAt');
          data.remove('assignedOfficerId');
          data['createdAt'] = FieldValue.serverTimestamp();

          transaction.set(verificationRef, data);

          if (!existingShop.exists) {
            transaction.set(shopRef, {
              'id': model.uid,
              'ownerUid': model.uid,
              'name': model.shopName,
              'nameLower': SearchTokenUtils.generateNameLower(model.shopName),
              'searchTokens': SearchTokenUtils.generateTokens(model.shopName),
              'address': {
                'fullAddress': model.shopAddress,
                'street': model.shopAddress,
                'area': '',
                'district': '',
              },
              'status': 'draft',
              'verificationStatus': model.status.name,
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
              'ratingAverage': 0.0,
              'ratingCount': 0,
              'followerCount': 0,
            });
          }
        } else {
          // Resubmission
          final appData = existingApp.data()!;
          final status = appData['status'] as String?;
          if (status == VerificationStatus.approved.name) {
            throw Exception('Cannot resubmit an approved application.');
          }

          transaction.update(verificationRef, {
            'status': VerificationStatus.submitted.name,
            'shopName': model.shopName,
            'shopAddress': model.shopAddress,
            'nidNumber': model.nidNumber,
            'nidFrontImageUrl': model.nidFrontImageUrl,
            'nidBackImageUrl': model.nidBackImageUrl,
            'submittedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

          if (existingShop.exists) {
            transaction.update(shopRef, {
              'name': model.shopName,
              'nameLower': SearchTokenUtils.generateNameLower(model.shopName),
              'searchTokens': SearchTokenUtils.generateTokens(model.shopName),
              'address': {
                'fullAddress': model.shopAddress,
                'street': model.shopAddress,
                'area': '',
                'district': '',
              },
              'verificationStatus': VerificationStatus.submitted.name,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          } else {
            transaction.set(shopRef, {
              'id': model.uid,
              'ownerUid': model.uid,
              'name': model.shopName,
              'nameLower': SearchTokenUtils.generateNameLower(model.shopName),
              'searchTokens': SearchTokenUtils.generateTokens(model.shopName),
              'address': {
                'fullAddress': model.shopAddress,
                'street': model.shopAddress,
                'area': '',
                'district': '',
              },
              'status': 'draft',
              'verificationStatus': VerificationStatus.submitted.name,
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
              'ratingAverage': 0.0,
              'ratingCount': 0,
              'followerCount': 0,
            });
          }
        }
      });
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to submit application: $e');
    }
  }

  /// Get the current verification application for a user
  Future<Result<SellerVerificationModel?>> getVerification(String uid) async {
    try {
      final doc = await _firestore
          .collection(FirestorePaths.sellerApplications)
          .doc(uid)
          .get();
      if (!doc.exists) {
        return Result.success(null);
      }
      return Result.success(
        SellerVerificationModel.fromMap(doc.data()!, docId: doc.id),
      );
    } catch (e) {
      return Result.failure('Failed to fetch verification status: $e');
    }
  }

  /// Get all pending verifications (for Admins)
  Future<Result<List<SellerVerificationModel>>>
  getPendingVerifications() async {
    try {
      final snapshot = await _firestore
          .collection(FirestorePaths.sellerApplications)
          .where('status', isEqualTo: VerificationStatus.submitted.name)
          .orderBy('submittedAt', descending: true)
          .get();

      final applications = snapshot.docs
          .map(
            (doc) => SellerVerificationModel.fromMap(doc.data(), docId: doc.id),
          )
          .toList();

      return Result.success(applications);
    } catch (e) {
      return Result.failure('Failed to fetch pending applications: $e');
    }
  }

  /// Admin review application: Approve, Reject, or Request More Info (Rule 7.1 & Rule 18)
  Future<Result<void>> reviewApplication({
    required String sellerUid,
    required VerificationStatus newStatus,
    String? adminNote,
    String? rejectionReason,
  }) async {
    try {
      final appRef = _firestore
          .collection(FirestorePaths.sellerApplications)
          .doc(sellerUid);
      final userRef = _firestore
          .collection(FirestorePaths.users)
          .doc(sellerUid);

      await _firestore.runTransaction((transaction) async {
        final appSnap = await transaction.get(appRef);
        if (!appSnap.exists) {
          throw Exception('Application does not exist.');
        }

        final appData = appSnap.data()!;
        final currentStatus = appData['status'] as String?;

        if (currentStatus == VerificationStatus.approved.name) {
          throw Exception('Application is already in a terminal state.');
        }
        if (currentStatus == VerificationStatus.rejected.name || 
            currentStatus == VerificationStatus.moreInfoRequired.name) {
          throw Exception('Cannot review an application that is $currentStatus. The user must resubmit.');
        }

        final userSnap = await transaction.get(userRef);
        if (!userSnap.exists) {
          throw Exception('User does not exist.');
        }
        final userRole = userSnap.data()!['role'] as String?;
        if (newStatus == VerificationStatus.approved && (userRole == 'admin' || userRole == 'super_admin')) {
          throw Exception('Admins cannot be converted to sellers.');
        }

        // Perform all READS before WRITES
        String shopDraftId = appData['shopDraftId'] as String? ?? sellerUid;
        final shopRef = _firestore
            .collection(FirestorePaths.shops)
            .doc(shopDraftId);
        final shopSnap = await transaction.get(shopRef);

        if (newStatus == VerificationStatus.approved) {
          if (!shopSnap.exists) {
            throw Exception('Expected draft shop does not exist.');
          }
          if (shopSnap.data()!['status'] != 'draft') {
            throw Exception('Shop must be in draft status to activate.');
          }
        }

        final Map<String, dynamic> updateData = {
          'status': newStatus.name,
          'reviewedAt': FieldValue.serverTimestamp(),
        };

        if (newStatus == VerificationStatus.approved) {
          updateData['approvedAt'] = FieldValue.serverTimestamp();
        } else if (newStatus == VerificationStatus.rejected) {
          updateData['rejectedAt'] = FieldValue.serverTimestamp();
          if (rejectionReason != null) {
            updateData['rejectionReason'] = rejectionReason;
          }
        } else if (newStatus == VerificationStatus.groundVerificationScheduled) {
          updateData['groundVerificationScheduledAt'] = FieldValue.serverTimestamp();
        }

        if (adminNote != null) {
          updateData['adminComments'] = FieldValue.arrayUnion([adminNote]);
        }

        // 1. Update seller application
        transaction.update(appRef, updateData);

        // 2. Update user verification status and role if approved
        final Map<String, dynamic> userUpdate = {
          'verificationStatus': newStatus.name,
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (newStatus == VerificationStatus.approved) {
          userUpdate['role'] = 'seller';
          userUpdate['sellerId'] = sellerUid;
        }
        transaction.update(userRef, userUpdate);

        // 3. If approved, activate shop in shops collection
        if (newStatus == VerificationStatus.approved) {
          transaction.update(shopRef, {
            'status': 'active',
            'verificationStatus': VerificationStatus.approved.name,
            'verifiedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        // 4. Write audit log
        final auditRef = _firestore.collection(FirestorePaths.auditLogs).doc();
        transaction.set(auditRef, {
          'id': auditRef.id,
          'action': 'seller_verification_${newStatus.name}',
          'targetId': sellerUid,
          'targetType': 'seller_application',
          'adminNote': adminNote ?? rejectionReason ?? '',
          'adminId': FirebaseAuth.instance.currentUser?.uid ?? 'admin',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      return Result.success(null);
    } catch (e) {
      return Result.failure(
        'Failed to review application: ${e.toString().replaceAll('Exception: ', '')}',
      );
    }
  }
}
