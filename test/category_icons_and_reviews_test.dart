import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chawa/core/utils/category_icon_helper.dart';
import 'package:chawa/data/models/category_model.dart';
import 'package:chawa/data/models/review_model.dart';

void main() {
  group('CategoryIconHelper Tests', () {
    test('Preset lookup returns corresponding CategoryPresetIcon', () {
      final preset = CategoryIconHelper.getPresetById('electronics');
      expect(preset, isNotNull);
      expect(preset!.icon, equals(Icons.devices_rounded));
      expect(preset.label, contains('Electronics'));

      final fashion = CategoryIconHelper.getPresetById('fashion');
      expect(fashion, isNotNull);
      expect(fashion!.icon, equals(Icons.checkroom_rounded));
    });

    test('isWebUrl correctly identifies HTTP/HTTPS URLs vs preset keys', () {
      expect(CategoryIconHelper.isWebUrl('https://cdn.example.com/icon.png'), isTrue);
      expect(CategoryIconHelper.isWebUrl('http://cdn.example.com/icon.jpg'), isTrue);
      expect(CategoryIconHelper.isWebUrl('electronics'), isFalse);
      expect(CategoryIconHelper.isWebUrl('fashion'), isFalse);
      expect(CategoryIconHelper.isWebUrl(''), isFalse);
      expect(CategoryIconHelper.isWebUrl(null), isFalse);
    });

    test('Resolves direct preset key stored in category.iconUrl', () {
      const cat = CategoryModel(
        id: 'cat_1',
        nameEn: 'My Custom Tech Shop',
        slug: 'my-custom-tech',
        iconUrl: 'gaming',
      );
      final resolved = CategoryIconHelper.resolveCategoryIcon(cat);
      expect(resolved.id, equals('gaming'));
      expect(resolved.icon, equals(Icons.sports_esports_rounded));
    });

    test('Fuzzy matches standard e-commerce categories accurately', () {
      // 1. Electronics
      final catElectronics = CategoryModel(
        id: 'c1',
        nameEn: 'Electronics',
        slug: 'electronics',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catElectronics).icon,
        equals(Icons.devices_rounded),
      );

      // 2. Fashion
      final catFashion = CategoryModel(
        id: 'c2',
        nameEn: 'Fashion',
        slug: 'fashion',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catFashion).icon,
        equals(Icons.checkroom_rounded),
      );

      // 3. Groceries
      final catGroceries = CategoryModel(
        id: 'c3',
        nameEn: 'Groceries',
        slug: 'groceries',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catGroceries).icon,
        equals(Icons.local_grocery_store_rounded),
      );

      // 4. Beauty & Health
      final catBeauty = CategoryModel(
        id: 'c4',
        nameEn: 'Beauty & Health',
        slug: 'beauty-health',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catBeauty).icon,
        equals(Icons.spa_rounded),
      );

      // 5. Home & Living
      final catHome = CategoryModel(
        id: 'c5',
        nameEn: 'Home & Living',
        slug: 'home-living',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catHome).icon,
        equals(Icons.weekend_rounded),
      );

      // 6. Sports & Outdoors
      final catSports = CategoryModel(
        id: 'c6',
        nameEn: 'Sports & Outdoors',
        slug: 'sports-outdoors',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catSports).icon,
        equals(Icons.fitness_center_rounded),
      );

      // 7. Books & Stationery
      final catBooks = CategoryModel(
        id: 'c7',
        nameEn: 'Books & Stationery',
        slug: 'books-stationery',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catBooks).icon,
        equals(Icons.auto_stories_rounded),
      );

      // 8. Baby, Kids & Toys
      final catKids = CategoryModel(
        id: 'c8',
        nameEn: 'Baby & Kids',
        slug: 'baby-kids',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catKids).icon,
        equals(Icons.child_care_rounded),
      );

      // 9. Automotive
      final catAuto = CategoryModel(
        id: 'c9',
        nameEn: 'Automotive & Motors',
        slug: 'automotive-motors',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catAuto).icon,
        equals(Icons.directions_car_rounded),
      );

      // 10. Jewelry
      final catJewelry = CategoryModel(
        id: 'c10',
        nameEn: 'Jewelry & Watches',
        slug: 'jewelry-watches',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catJewelry).icon,
        equals(Icons.watch_rounded),
      );

      // 11. Pets
      final catPets = CategoryModel(
        id: 'c11',
        nameEn: 'Pet Supplies',
        slug: 'pet-supplies',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catPets).icon,
        equals(Icons.pets_rounded),
      );
    });

    test('Bilingual Bangla fuzzy matching accurately identifies categories', () {
      final catBnElectro = CategoryModel(
        id: 'b1',
        nameEn: 'Gadgets',
        nameBn: 'ইলেকট্রনিক্স ও প্রযুক্তি',
        slug: 'gadgets',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catBnElectro).id,
        equals('electronics'),
      );

      final catBnClothing = CategoryModel(
        id: 'b2',
        nameEn: 'Clothing',
        nameBn: 'ছেলেদের পোশাক',
        slug: 'clothing',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catBnClothing).id,
        equals('fashion'),
      );

      final catBnGroceries = CategoryModel(
        id: 'b3',
        nameEn: 'Food Store',
        nameBn: 'মুদি বাজার',
        slug: 'food-store',
      );
      expect(
        CategoryIconHelper.resolveCategoryIcon(catBnGroceries).id,
        equals('groceries'),
      );
    });
  });

  group('ReviewModel and Sorting Tests', () {
    test('ReviewModel.fromMap parses multiple date formats without crashing', () {
      final now = DateTime.now();

      // Timestamp format
      final r1 = ReviewModel.fromMap({
        'orderId': 'ord_1',
        'productId': 'prod_1',
        'customerId': 'cust_1',
        'shopId': 'shop_1',
        'rating': 5,
        'createdAt': Timestamp.fromDate(now),
      }, docId: 'rev_1');
      expect(r1.createdAt.millisecondsSinceEpoch, equals(now.millisecondsSinceEpoch));

      // DateTime format
      final r2 = ReviewModel.fromMap({
        'orderId': 'ord_2',
        'productId': 'prod_1',
        'customerId': 'cust_2',
        'shopId': 'shop_1',
        'rating': 4,
        'createdAt': now,
      }, docId: 'rev_2');
      expect(r2.createdAt.millisecondsSinceEpoch, equals(now.millisecondsSinceEpoch));

      // ISO String format
      final r3 = ReviewModel.fromMap({
        'orderId': 'ord_3',
        'productId': 'prod_1',
        'customerId': 'cust_3',
        'shopId': 'shop_1',
        'rating': 3,
        'createdAt': now.toIso8601String(),
      }, docId: 'rev_3');
      expect(r3.createdAt.millisecondsSinceEpoch, equals(now.millisecondsSinceEpoch));

      // Null format (e.g. pending Firestore serverTimestamp)
      final r4 = ReviewModel.fromMap({
        'orderId': 'ord_4',
        'productId': 'prod_1',
        'customerId': 'cust_4',
        'shopId': 'shop_1',
        'rating': 5,
        'createdAt': null,
      }, docId: 'rev_4');
      expect(r4.createdAt, isNotNull);
    });

    test('In-memory filtering and descending createdAt sorting works as expected', () {
      final older = DateTime.now().subtract(const Duration(days: 2));
      final newer = DateTime.now().subtract(const Duration(hours: 1));

      final reviews = [
        ReviewModel(
          id: '1',
          orderId: 'o1',
          productId: 'p1',
          customerId: 'c1',
          shopId: 's1',
          rating: 4,
          status: 'visible',
          createdAt: older,
        ),
        ReviewModel(
          id: '2',
          orderId: 'o2',
          productId: 'p1',
          customerId: 'c2',
          shopId: 's1',
          rating: 5,
          status: 'hidden', // Should be filtered out
          createdAt: newer,
        ),
        ReviewModel(
          id: '3',
          orderId: 'o3',
          productId: 'p1',
          customerId: 'c3',
          shopId: 's1',
          rating: 5,
          status: 'visible',
          createdAt: newer,
        ),
      ];

      final filtered = reviews
          .where((r) => r.status == 'visible' || r.status.isEmpty)
          .toList();
      filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      expect(filtered.length, equals(2));
      expect(filtered.first.id, equals('3')); // Newer is first
      expect(filtered.last.id, equals('1')); // Older is second
    });

    test('ReviewModel serializes and deserializes riderId properly', () {
      final review = ReviewModel(
        id: 'rev_100',
        orderId: 'order_100',
        productId: 'prod_100',
        customerId: 'cust_100',
        shopId: 'shop_100',
        riderId: 'rider_100',
        rating: 5,
        comment: 'Super fast delivery and polite rider!',
        createdAt: DateTime.now(),
      );

      final map = review.toMap();
      expect(map['riderId'], equals('rider_100'));
      expect(map['rating'], equals(5));

      final restored = ReviewModel.fromMap(map, docId: 'rev_100');
      expect(restored.riderId, equals('rider_100'));
      expect(restored.rating, equals(5));
      expect(restored.comment, contains('polite rider'));
    });

    test('Rider rating calculation correctly aggregates 5-star reviews', () {
      // Case 1: First review for a rider (0 previous reviews)
      double currentRating = 5.0;
      int currentCount = 0;
      int newRating = 5;

      int newCount = currentCount + 1;
      double newAvg = double.parse(
        (((currentRating * currentCount) + newRating) / newCount).toStringAsFixed(1),
      );
      expect(newCount, equals(1));
      expect(newAvg, equals(5.0));

      // Case 2: Subsequent 5-star review (previously 4.0 with 1 review)
      currentRating = 4.0;
      currentCount = 1;
      newRating = 5;

      newCount = currentCount + 1;
      newAvg = double.parse(
        (((currentRating * currentCount) + newRating) / newCount).toStringAsFixed(1),
      );
      expect(newCount, equals(2));
      expect(newAvg, equals(4.5));
    });
  });
}
