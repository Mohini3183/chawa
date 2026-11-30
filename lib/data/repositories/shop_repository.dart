import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/firestore_paths.dart';
import '../../core/utils/result.dart';
import '../../core/utils/paginated_data.dart';
import '../models/shop_model.dart';

final shopRepositoryProvider = Provider<ShopRepository>((ref) {
  return ShopRepository(firestore: FirebaseFirestore.instance);
});

class ShopRepository {
  final FirebaseFirestore _firestore;

  ShopRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  Future<Result<PaginatedData<ShopModel>>> getVerifiedShops({
    int limit = 10,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      var query = _firestore
          .collection(FirestorePaths.shops)
          .where('status', isEqualTo: 'active')
          .orderBy('createdAt', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();

      final shops = snapshot.docs
          .map((doc) => ShopModel.fromMap(doc.data(), docId: doc.id))
          .toList();

      if (shops.isEmpty && startAfter == null) {
        return Result.success(PaginatedData(data: [], hasMore: false));
      }

      final lastDoc = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
      final hasMore = snapshot.docs.length == limit;

      return Result.success(
        PaginatedData(data: shops, lastDoc: lastDoc, hasMore: hasMore),
      );
    } catch (e) {
      return Result.failure('Failed to load shops: $e');
    }
  }

  Future<Result<ShopModel>> getShop(String shopId) async {
    try {
      final doc = await _firestore
          .collection(FirestorePaths.shops)
          .doc(shopId)
          .get();
      if (!doc.exists) {
        return Result.failure('Shop not found');
      }

      return Result.success(ShopModel.fromMap(doc.data()!, docId: doc.id));
    } catch (e) {
      return Result.failure('Failed to get shop: $e');
    }
  }

  Future<Result<void>> updateShop(
    String shopId,
    Map<String, dynamic> data,
  ) async {
    try {
      data['updatedAt'] = FieldValue.serverTimestamp();
      await _firestore
          .collection(FirestorePaths.shops)
          .doc(shopId)
          .update(data);
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to update shop: $e');
    }
  }
}
