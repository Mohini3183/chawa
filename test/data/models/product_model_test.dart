import 'package:flutter_test/flutter_test.dart';
import 'package:chawa/data/models/product_model.dart';
import 'package:chawa/data/models/enums/shop_status.dart';

void main() {
  group('ProductModel Tests', () {
    test('ProductModel supports optional videoUrl in constructor, fromMap, and copyWith', () {
      final now = DateTime.now();
      final product = ProductModel(
        id: 'p123',
        sellerUid: 'seller789',
        shopId: 'shop456',
        name: 'Organic Honey',
        nameLower: 'organic honey',
        categoryId: 'Grocery',
        description: 'Pure natural forest honey',
        price: 450.0,
        finalPrice: 400.0,
        stockQuantity: 25,
        status: ProductStatus.active,
        imageAssetIds: ['https://example.com/honey.jpg'],
        videoUrl: 'https://storage.supabase.co/videos/honey_reel.mp4',
        isPublic: true,
        createdAt: now,
        updatedAt: now,
      );

      expect(product.videoUrl, 'https://storage.supabase.co/videos/honey_reel.mp4');

      final map = product.toMap();
      // toMap must strictly conform to Firestore security rules whitelist (26 fields)
      expect(map.containsKey('videoUrl'), isFalse);
      expect(map['name'], 'Organic Honey');
      expect(map['price'], 450.0);

      final mapWithVideo = {...map, 'videoUrl': 'https://storage.supabase.co/videos/honey_reel.mp4'};
      final fromMapProduct = ProductModel.fromMap(mapWithVideo, docId: 'p123');
      expect(fromMapProduct.videoUrl, 'https://storage.supabase.co/videos/honey_reel.mp4');
      expect(fromMapProduct.id, 'p123');
      expect(fromMapProduct.shopId, 'shop456');

      final updatedProduct = product.copyWith(videoUrl: 'https://storage.supabase.co/videos/honey_reel_v2.mp4');
      expect(updatedProduct.videoUrl, 'https://storage.supabase.co/videos/honey_reel_v2.mp4');
      expect(updatedProduct.name, 'Organic Honey');
    });

    test('ProductModel handles null videoUrl gracefully', () {
      final now = DateTime.now();
      final product = ProductModel(
        id: 'p124',
        sellerUid: 'seller789',
        shopId: 'shop456',
        name: 'Fresh Dates',
        nameLower: 'fresh dates',
        categoryId: 'Fruits',
        description: 'Premium Medjool Dates',
        price: 800.0,
        finalPrice: 800.0,
        stockQuantity: 10,
        status: ProductStatus.active,
        imageAssetIds: [],
        createdAt: now,
        updatedAt: now,
      );

      expect(product.videoUrl, isNull);

      final map = product.toMap();
      expect(map.containsKey('videoUrl'), isFalse);

      final fromMapProduct = ProductModel.fromMap(map, docId: 'p124');
      expect(fromMapProduct.videoUrl, isNull);
    });
  });
}
