import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:chawa/core/constants/firestore_paths.dart';
import 'package:chawa/data/models/product_model.dart';
import 'package:chawa/data/models/enums/shop_status.dart';
import 'package:chawa/data/repositories/wishlist_repository.dart';

void main() {
  group('Wishlist & Followed Shops Subsystem Tests', () {
    late FakeFirebaseFirestore fakeFirestore;
    late WishlistRepository repository;

    final sampleProduct = ProductModel(
      id: 'prod_wishlist_01',
      shopId: 'shop_01',
      sellerUid: 'seller_01',
      name: 'Wireless Mechanical Keyboard',
      nameLower: 'wireless mechanical keyboard',
      price: 4500.0,
      finalPrice: 4200.0,
      stockQuantity: 10,
      categoryId: 'electronics',
      status: ProductStatus.active,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      repository = WishlistRepository(firestore: fakeFirestore);
    });

    test('toggleWishlist adds item when not present, removes when already present', () async {
      const userId = 'user_shopper_01';

      // 1. First toggle: should ADD to wishlist
      final addResult = await repository.toggleWishlist(
        userId: userId,
        product: sampleProduct,
      );
      expect(addResult.isSuccess, isTrue);
      expect(addResult.value, isTrue, reason: 'First toggle should add item (returns true)');

      final docAfterAdd = await fakeFirestore
          .collection(FirestorePaths.users)
          .doc(userId)
          .collection('wishlist')
          .doc(sampleProduct.id)
          .get();
      expect(docAfterAdd.exists, isTrue);
      expect(docAfterAdd.data()!['name'], equals('Wireless Mechanical Keyboard'));

      // 2. Second toggle: should REMOVE from wishlist
      final removeResult = await repository.toggleWishlist(
        userId: userId,
        product: sampleProduct,
      );
      expect(removeResult.isSuccess, isTrue);
      expect(removeResult.value, isFalse, reason: 'Second toggle should remove item (returns false)');

      final docAfterRemove = await fakeFirestore
          .collection(FirestorePaths.users)
          .doc(userId)
          .collection('wishlist')
          .doc(sampleProduct.id)
          .get();
      expect(docAfterRemove.exists, isFalse);
    });

    test('toggleFollowShop adds and removes shop from user followed collection', () async {
      const userId = 'user_shopper_02';
      const shopId = 'shop_star_01';
      const shopName = 'Star Gadgets';

      // Seed shop document for follower counter update
      await fakeFirestore.collection(FirestorePaths.shops).doc(shopId).set({
        'id': shopId,
        'name': shopName,
        'followerCount': 0,
      });

      // 1. Follow shop
      final followResult = await repository.toggleFollowShop(
        userId: userId,
        shopId: shopId,
        shopName: shopName,
      );
      expect(followResult.isSuccess, isTrue);
      expect(followResult.value, isTrue, reason: 'First toggle should follow shop');

      final followDoc = await fakeFirestore
          .collection(FirestorePaths.users)
          .doc(userId)
          .collection('followedShops')
          .doc(shopId)
          .get();
      expect(followDoc.exists, isTrue);
      expect(followDoc.data()!['name'], equals(shopName));

      // 2. Unfollow shop
      final unfollowResult = await repository.toggleFollowShop(
        userId: userId,
        shopId: shopId,
        shopName: shopName,
      );
      expect(unfollowResult.isSuccess, isTrue);
      expect(unfollowResult.value, isFalse, reason: 'Second toggle should unfollow shop');

      final unfollowDoc = await fakeFirestore
          .collection(FirestorePaths.users)
          .doc(userId)
          .collection('followedShops')
          .doc(shopId)
          .get();
      expect(unfollowDoc.exists, isFalse);
    });
  });
}
