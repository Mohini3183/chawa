import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:chawa/features/customer/screens/product_details_screen.dart';
import 'package:chawa/features/customer/providers/product_details_provider.dart';
import 'package:chawa/data/repositories/review_repository.dart';
import 'package:chawa/data/repositories/wishlist_repository.dart';
import 'package:chawa/data/models/product_model.dart';
import 'package:chawa/data/models/enums/shop_status.dart';
import 'package:chawa/app/theme/app_theme.dart';

void main() {
  final sampleProduct = ProductModel(
    id: 'prod_test_001',
    sellerUid: 'seller_123',
    shopId: 'shop_123',
    name: 'Artisan Leather Bag',
    nameLower: 'artisan leather bag',
    categoryId: 'fashion',
    description: 'Handcrafted premium leather bag made with sustainable materials.',
    price: 3500.0,
    finalPrice: 2800.0,
    discountType: 'percentage',
    discountValue: 20.0,
    stockQuantity: 15,
    lowStockThreshold: 3,
    status: ProductStatus.active,
    isPublic: true,
    ratingAverage: 4.8,
    ratingCount: 12,
    salesCount: 45,
    primaryImageUrl: 'https://images.unsplash.com/photo-1548036328-c9fa89d128fa',
    imageAssetIds: [
      'https://images.unsplash.com/photo-1548036328-c9fa89d128fa',
      'https://images.unsplash.com/photo-1590874103328-eac38a683ce7',
    ],
    videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );

  Widget createTestWidget({required bool isDark, required ProductModel product}) {
    return ProviderScope(
      overrides: [
        productDetailsProvider('prod_test_001').overrideWith((ref) => Future.value(product)),
        productReviewsProvider('prod_test_001').overrideWith((ref) => Stream.value([])),
        wishlistIdsProvider.overrideWith((ref) => Stream.value([])),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
        home: const ProductDetailsScreen(productId: 'prod_test_001'),
      ),
    );
  }

  group('ProductDetailsScreen - UI Stability & Regression Tests', () {
    testWidgets('Renders product details without crashing in Light Mode', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      await tester.pumpWidget(createTestWidget(isDark: false, product: sampleProduct));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.text('Artisan Leather Bag'), findsOneWidget);
      expect(find.text('৳2800.0'), findsOneWidget);
      expect(find.text('৳3500.0'), findsOneWidget);
      expect(find.text('-20%'), findsOneWidget);
      expect(find.text('Add to Bag'), findsOneWidget);
      expect(find.text('Buy Now'), findsOneWidget);
      expect(find.text('Visit Store'), findsOneWidget);
    });

    testWidgets('Renders product details without crashing in Dark Mode', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      await tester.pumpWidget(createTestWidget(isDark: true, product: sampleProduct));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.text('Artisan Leather Bag'), findsOneWidget);
      expect(find.text('৳2800.0'), findsOneWidget);
    });

    testWidgets('Renders product with null video and single image gracefully', (tester) async {
      final minimalProduct = sampleProduct.copyWith(
        videoUrl: null,
        imageAssetIds: [],
        primaryImageUrl: null,
        discountType: null,
        discountValue: 0.0,
      );

      await tester.binding.setSurfaceSize(const Size(800, 1200));
      await tester.pumpWidget(createTestWidget(isDark: false, product: minimalProduct));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.text('Artisan Leather Bag'), findsOneWidget);
    });

    testWidgets('bottomNavigationBar is positioned at the bottom of viewport and does not occlude body', (tester) async {
      const surfaceSize = Size(397, 792);
      await tester.binding.setSurfaceSize(surfaceSize);

      await tester.pumpWidget(createTestWidget(isDark: true, product: sampleProduct));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);

      final buyNowFinder = find.text('Buy Now');
      expect(buyNowFinder, findsOneWidget);
      final buyNowRect = tester.getRect(buyNowFinder);

      // Verify Buy Now is anchored at the bottom of the screen (y >= 700), NOT vertically centered at y=362
      expect(buyNowRect.bottom, greaterThan(700.0));
      expect(buyNowRect.bottom, lessThanOrEqualTo(surfaceSize.height));

      // Verify product title is positioned above the bottom bar
      final titleFinder = find.text('Artisan Leather Bag');
      expect(titleFinder, findsOneWidget);
      final titleRect = tester.getRect(titleFinder);
      expect(titleRect.bottom, lessThan(buyNowRect.top));
    });
  });
}

