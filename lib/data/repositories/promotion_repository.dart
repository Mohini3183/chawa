import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/firestore_paths.dart';
import '../../core/utils/result.dart';
import '../models/promotion_model.dart';

final promotionRepositoryProvider = Provider<PromotionRepository>((ref) {
  return PromotionRepository(firestore: FirebaseFirestore.instance);
});

/// Live stream of active customer-facing promotions, coupons, scratch rewards, and story highlights.
final activeCustomerPromotionsProvider =
    StreamProvider<List<PromotionModel>>((ref) {
  return ref
      .watch(promotionRepositoryProvider)
      .streamPromotions(targetRole: 'customer');
});

class PromotionRepository {
  final FirebaseFirestore _firestore;

  PromotionRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  Stream<List<PromotionModel>> streamPromotions({
    String? targetRole,
    String? ownerId,
  }) {
    Query query = _firestore.collection(FirestorePaths.promotions);
    if (targetRole != null) {
      // Single-field equality filter on 'status' satisfies firestore.rules
      // and NEVER requires a composite index in Cloud Firestore.
      query = query.where('status', isEqualTo: PromotionStatus.active.name);
    }

    return query
        .snapshots()
        .map((snapshot) {
          final now = DateTime.now();
          return snapshot.docs
              .map(
                (doc) => PromotionModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  docId: doc.id,
                ),
              )
              .where((promo) {
                if (targetRole != null) {
                  if (promo.targetRole != targetRole &&
                      promo.targetRole != 'all') {
                    return false;
                  }
                  if (promo.startDate != null &&
                      now.isBefore(promo.startDate!)) {
                    return false;
                  }
                  if (promo.endDate != null && now.isAfter(promo.endDate!)) {
                    return false;
                  }
                }
                if (ownerId != null) {
                  if (promo.ownerId != ownerId &&
                      promo.ownerType != 'platform') {
                    return false;
                  }
                }
                return true;
              })
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        })
        .handleError((_) => <PromotionModel>[]);
  }

  /// Streams vouchers and scratch card rewards created by a specific Seller.
  Stream<List<PromotionModel>> streamSellerVouchers(String sellerUid) {
    return _firestore
        .collection(FirestorePaths.promotions)
        .where('ownerId', isEqualTo: sellerUid)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map(
                (doc) => PromotionModel.fromMap(
                  doc.data(),
                  docId: doc.id,
                ),
              )
              .where((p) => p.status != PromotionStatus.archived)
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        })
        .handleError((_) => <PromotionModel>[]);
  }

  Future<Result<String>> createPromotion(PromotionModel promotion) async {
    try {
      final doc = await _firestore
          .collection(FirestorePaths.promotions)
          .add(promotion.toMap());
      return Result.success(doc.id);
    } catch (e) {
      return Result.failure('Failed to create promotion: $e');
    }
  }

  Future<Result<void>> updatePromotion(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      data['updatedAt'] = FieldValue.serverTimestamp();
      await _firestore
          .collection(FirestorePaths.promotions)
          .doc(id)
          .update(data);
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to update promotion: $e');
    }
  }
}
