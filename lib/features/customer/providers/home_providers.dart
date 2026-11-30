import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/shop_repository.dart';

final homeCategoriesProvider = FutureProvider<List<CategoryModel>>((ref) async {
  final repo = ref.watch(categoryRepositoryProvider);
  final result = await repo.getCategories();
  if (result.isFailure) return [];
  final activeCategories = result.value!;

  // Prioritize categories that currently have products in the catalog
  final productRepo = ref.watch(productRepositoryProvider);
  final productsResult = await productRepo.getPopularProducts(limit: 100);
  if (productsResult.isSuccess && productsResult.value!.data.isNotEmpty) {
    final activeProductCategoryIds = productsResult.value!.data
        .map((p) => p.categoryId)
        .where((id) => id.isNotEmpty)
        .toSet();

    final withProducts = activeCategories
        .where((cat) => activeProductCategoryIds.contains(cat.id))
        .toList();
    if (withProducts.isNotEmpty) {
      return withProducts;
    }
  }

  // Fallback: Show only top 6 curated active categories so home screen remains clean and focused
  return activeCategories.take(6).toList();
});

final homeShopsProvider = FutureProvider<List<ShopModel>>((ref) async {
  final repo = ref.watch(shopRepositoryProvider);
  final result = await repo.getVerifiedShops();
  if (result.isFailure) return [];
  return result.value!.data;
});

final homeProductsProvider = FutureProvider<List<ProductModel>>((ref) async {
  final repo = ref.watch(productRepositoryProvider);
  final result = await repo.getPopularProducts();
  if (result.isFailure) return [];
  return result.value!.data;
});
