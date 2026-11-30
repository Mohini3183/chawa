import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:chawa/core/constants/firestore_paths.dart';
import 'package:chawa/core/utils/search_token_utils.dart';
import 'package:chawa/data/models/product_model.dart';
import 'package:chawa/data/models/enums/shop_status.dart';
import 'package:chawa/data/repositories/product_repository.dart';

void main() {
  group('Product Catalog & Inventory Tests', () {
    late FakeFirebaseFirestore fakeFirestore;
    late ProductRepository repository;

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      repository = ProductRepository(firestore: fakeFirestore);
    });

    test('getPopularProducts returns active, public products', () async {
      // 1. Seed active public product
      await fakeFirestore.collection(FirestorePaths.products).doc('prod_1').set({
        'id': 'prod_1',
        'shopId': 'shop_1',
        'sellerUid': 'seller_1',
        'name': 'Wireless Noise Cancelling Earbuds',
        'price': 3500.0,
        'finalPrice': 3200.0,
        'stockQuantity': 15,
        'status': 'active',
        'isPublic': true,
        'createdAt': DateTime.now(),
        'updatedAt': DateTime.now(),
      });

      // 2. Seed draft / private product (should not appear in public feed)
      await fakeFirestore.collection(FirestorePaths.products).doc('prod_2').set({
        'id': 'prod_2',
        'shopId': 'shop_1',
        'sellerUid': 'seller_1',
        'name': 'Draft Sneaker Prototype',
        'price': 5000.0,
        'finalPrice': 5000.0,
        'stockQuantity': 5,
        'status': 'draft',
        'isPublic': false,
        'createdAt': DateTime.now(),
        'updatedAt': DateTime.now(),
      });

      final result = await repository.getPopularProducts(limit: 10);
      expect(result.isSuccess, isTrue);
      expect(result.value!.data.length, equals(1));
      expect(result.value!.data.first.id, equals('prod_1'));
      expect(result.value!.data.first.name, equals('Wireless Noise Cancelling Earbuds'));
    });

    test('getProduct returns single product model or fails when non-existent', () async {
      await fakeFirestore.collection(FirestorePaths.products).doc('prod_single').set({
        'id': 'prod_single',
        'shopId': 'shop_1',
        'sellerUid': 'seller_1',
        'name': 'Organic Basmati Rice 5kg',
        'price': 600.0,
        'finalPrice': 550.0,
        'stockQuantity': 10,
        'status': 'active',
        'isPublic': true,
        'createdAt': DateTime.now(),
        'updatedAt': DateTime.now(),
      });

      final foundResult = await repository.getProduct('prod_single');
      expect(foundResult.isSuccess, isTrue);
      expect(foundResult.value!.name, equals('Organic Basmati Rice 5kg'));
      expect(foundResult.value!.price, equals(600.0));
      expect(foundResult.value!.finalPrice, equals(550.0));

      final missingResult = await repository.getProduct('prod_nonexistent');
      expect(missingResult.isFailure, isTrue);
      expect(missingResult.error, contains('Product not found'));
    });

    test('getShopProducts returns only products belonging to the seller', () async {
      await fakeFirestore.collection(FirestorePaths.products).doc('prod_shopA_1').set({
        'id': 'prod_shopA_1',
        'shopId': 'shop_A',
        'sellerUid': 'shop_A',
        'name': 'Shop A Item 1',
        'price': 100.0,
        'finalPrice': 100.0,
        'stockQuantity': 5,
        'status': 'active',
        'isPublic': true,
        'createdAt': DateTime.now(),
        'updatedAt': DateTime.now(),
      });

      await fakeFirestore.collection(FirestorePaths.products).doc('prod_shopB_1').set({
        'id': 'prod_shopB_1',
        'shopId': 'shop_B',
        'sellerUid': 'shop_B',
        'name': 'Shop B Item 1',
        'price': 200.0,
        'finalPrice': 200.0,
        'stockQuantity': 3,
        'status': 'active',
        'isPublic': true,
        'createdAt': DateTime.now(),
        'updatedAt': DateTime.now(),
      });

      final shopAResult = await repository.getShopProducts('shop_A');
      expect(shopAResult.isSuccess, isTrue);
      expect(shopAResult.value!.data.length, equals(1));
      expect(shopAResult.value!.data.first.name, equals('Shop A Item 1'));
    });

    test('SearchTokenUtils generates normalized prefix tokens for search', () {
      final tokens = SearchTokenUtils.generateTokens('Premium Leather Jacket');

      expect(tokens.contains('premium'), isTrue);
      expect(tokens.contains('leather'), isTrue);
      expect(tokens.contains('jacket'), isTrue);
      expect(tokens.contains('p'), isTrue);
      expect(tokens.contains('pr'), isTrue);
      expect(tokens.contains('pre'), isTrue);
      expect(tokens.contains('l'), isTrue);
      expect(tokens.contains('le'), isTrue);
      expect(tokens.contains('j'), isTrue);
      expect(tokens.contains('ja'), isTrue);
      expect(tokens.contains('premium leather'), isTrue);
    });

    test('ProductModel stock helper calculations (inStock, lowStock)', () {
      final inStockProduct = ProductModel(
        id: 'p1',
        shopId: 's1',
        sellerUid: 'u1',
        name: 'In Stock Item',
        nameLower: 'in stock item',
        price: 100,
        finalPrice: 100,
        stockQuantity: 12,
        lowStockThreshold: 5,
        categoryId: 'cat1',
        status: ProductStatus.active,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      expect(inStockProduct.isInStock, isTrue);
      expect(inStockProduct.isLowStock, isFalse);

      final lowStockProduct = inStockProduct.copyWith(stockQuantity: 3);
      expect(lowStockProduct.isInStock, isTrue);
      expect(lowStockProduct.isLowStock, isTrue);

      final outOfStockProduct = inStockProduct.copyWith(stockQuantity: 0);
      expect(outOfStockProduct.isInStock, isFalse);
      expect(outOfStockProduct.isOutOfStock, isTrue);
      expect(outOfStockProduct.isLowStock, isFalse);
    });
  });
}
