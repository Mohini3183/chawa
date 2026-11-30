import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../../data/models/product_model.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/models/video_model.dart';
import '../../../data/repositories/video_repository.dart';

final shopProfileProvider = FutureProvider.family<ShopModel, String>((
  ref,
  shopId,
) async {
  final repo = ref.watch(shopRepositoryProvider);
  final result = await repo.getShop(shopId);
  if (result.isFailure) throw result.error!;
  return result.value!;
});

// A provider for getting products for a specific shop.
final shopProductsProvider = FutureProvider.family<List<ProductModel>, String>((
  ref,
  shopId,
) async {
  final repo = ref.watch(productRepositoryProvider);
  final result = await repo.getShopProducts(shopId, publicOnly: true);
  if (result.isFailure) throw result.error!;
  return result.value!.data;
});

// A provider for getting promotional reels for a specific shop.
final shopReelsProvider = FutureProvider.family<List<VideoModel>, String>((
  ref,
  shopId,
) async {
  final repo = ref.watch(videoRepositoryProvider);
  final result = await repo.getShopVideos(shopId, approvedOnly: true);
  if (result.isFailure) return [];
  return result.value!.data;
});

