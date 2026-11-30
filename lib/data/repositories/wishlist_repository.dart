import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/firestore_paths.dart';
import '../../core/utils/result.dart';
import '../models/product_model.dart';
import 'auth_repository.dart';

final wishlistRepositoryProvider = Provider<WishlistRepository>((ref) {
  return WishlistRepository(firestore: FirebaseFirestore.instance);
});

/// Stream of saved product IDs for the current user
final wishlistIdsProvider = StreamProvider.autoDispose<List<String>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null || user.isAnonymous) return Stream.value([]);
  return ref.watch(wishlistRepositoryProvider).getWishlistIds(user.uid);
});

/// Stream of followed shop IDs for the current user
final followedShopIdsProvider = StreamProvider.autoDispose<List<String>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null || user.isAnonymous) return Stream.value([]);
  return ref.watch(wishlistRepositoryProvider).getFollowedShopIds(user.uid);
});

/// Stream of full ProductModel items saved in user's wishlist
final wishlistProductsProvider = StreamProvider.autoDispose<List<ProductModel>>(
  (ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user == null || user.isAnonymous) return Stream.value([]);
    return ref.watch(wishlistRepositoryProvider).getWishlistProducts(user.uid);
  },
);

/// Stream of followed shops data
final followedShopsListProvider =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
      final user = ref.watch(authStateProvider).valueOrNull;
      if (user == null || user.isAnonymous) return Stream.value([]);
      return ref.watch(wishlistRepositoryProvider).getFollowedShops(user.uid);
    });

class WishlistRepository {
  final FirebaseFirestore _firestore;

  WishlistRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  Stream<List<String>> getWishlistIds(String userId) {
    return _firestore
        .collection(FirestorePaths.users)
        .doc(userId)
        .collection('wishlist')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toList());
  }

  Stream<List<ProductModel>> getWishlistProducts(String userId) {
    return _firestore
        .collection(FirestorePaths.users)
        .doc(userId)
        .collection('wishlist')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ProductModel.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  Stream<List<String>> getFollowedShopIds(String userId) {
    return _firestore
        .collection(FirestorePaths.users)
        .doc(userId)
        .collection('followedShops')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toList());
  }

  Stream<List<Map<String, dynamic>>> getFollowedShops(String userId) {
    return _firestore
        .collection(FirestorePaths.users)
        .doc(userId)
        .collection('followedShops')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  Future<Result<bool>> toggleWishlist({
    required String userId,
    required ProductModel product,
  }) async {
    try {
      final docRef = _firestore
          .collection(FirestorePaths.users)
          .doc(userId)
          .collection('wishlist')
          .doc(product.id);

      DocumentSnapshot doc;
      try {
        doc = await docRef.get(const GetOptions(source: Source.cache));
      } catch (_) {
        doc = await docRef.get();
      }

      if (doc.exists) {
        await docRef.delete();
        return Result.success(false); // Removed
      } else {
        await docRef.set(product.toMap());
        return Result.success(true); // Added
      }
    } catch (e) {
      return Result.failure('Failed to update wishlist: $e');
    }
  }

  Future<Result<bool>> toggleFollowShop({
    required String userId,
    required String shopId,
    required String shopName,
    String? logoUrl,
  }) async {
    try {
      final userFollowRef = _firestore
          .collection(FirestorePaths.users)
          .doc(userId)
          .collection('followedShops')
          .doc(shopId);

      final shopFollowerRef = _firestore
          .collection(FirestorePaths.shops)
          .doc(shopId)
          .collection('followers')
          .doc(userId);

      DocumentSnapshot doc;
      try {
        doc = await userFollowRef.get(const GetOptions(source: Source.cache));
      } catch (_) {
        doc = await userFollowRef.get();
      }

      if (doc.exists) {
        await userFollowRef.delete();
        try {
          await shopFollowerRef.delete();
        } catch (_) {}
        return Result.success(false); // Unfollowed
      } else {
        await userFollowRef.set({
          'shopId': shopId,
          'name': shopName,
          'logoUrl': logoUrl ?? '',
          'followedAt': FieldValue.serverTimestamp(),
        });
        try {
          await shopFollowerRef.set({
            'userId': userId,
            'followedAt': FieldValue.serverTimestamp(),
          });
        } catch (_) {}
        return Result.success(true); // Followed
      }
    } catch (e) {
      return Result.failure('Failed to update shop follow: $e');
    }
  }

  /// Retrieves list of user IDs following a specific shop
  Future<List<String>> getShopFollowerIds(String shopId) async {
    final List<String> followerIds = [];
    try {
      // 1. Direct query on shop's followers subcollection
      final snap = await _firestore
          .collection(FirestorePaths.shops)
          .doc(shopId)
          .collection('followers')
          .get();

      for (final doc in snap.docs) {
        followerIds.add(doc.id);
      }
    } catch (_) {}

    // 2. Fallback to collectionGroup if subcollection query was empty
    if (followerIds.isEmpty) {
      try {
        final groupSnap = await _firestore
            .collectionGroup('followedShops')
            .where('shopId', isEqualTo: shopId)
            .get();

        for (final doc in groupSnap.docs) {
          final parentUserDoc = doc.reference.parent.parent;
          if (parentUserDoc != null && !followerIds.contains(parentUserDoc.id)) {
            followerIds.add(parentUserDoc.id);
          }
        }
      } catch (_) {}
    }

    return followerIds;
  }

  /// Notifies all users following a shop when a new product or video is posted
  Future<void> notifyShopFollowers({
    required String shopId,
    required String shopName,
    required String title,
    required String body,
    required String type,
    required String deepLink,
  }) async {
    try {
      final followerIds = await getShopFollowerIds(shopId);
      if (followerIds.isEmpty) return;

      final batch = _firestore.batch();
      for (final followerId in followerIds) {
        final notifRef = _firestore
            .collection(FirestorePaths.users)
            .doc(followerId)
            .collection('notifications')
            .doc();

        batch.set(notifRef, {
          'id': notifRef.id,
          'userId': followerId,
          'title': title,
          'body': body,
          'type': type,
          'deepLink': deepLink,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } catch (e) {
      // Non-fatal background error
    }
  }
}
