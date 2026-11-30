import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/video_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/video_repository.dart';

/// Provides the current active seller's Shop ID (stored in sellerId, falling back to uid)
final currentShopIdProvider = FutureProvider<String?>((ref) async {
  final authRepo = ref.watch(authRepositoryProvider);
  final user = authRepo.currentUser;
  if (user == null) return null;

  final profileResult = await authRepo.getCurrentUserProfile();
  if (profileResult.isSuccess) {
    return profileResult.value!.sellerId ?? user.uid;
  }
  return user.uid;
});

/// Fetches all products owned by the current seller
final sellerProductsProvider = FutureProvider<List<ProductModel>>((ref) async {
  final shopId = await ref.watch(currentShopIdProvider.future);
  if (shopId == null) return [];

  final repo = ref.watch(productRepositoryProvider);
  final result = await repo.getShopProducts(shopId);

  if (result.isFailure) return [];
  return result.value!.data;
});

/// Fetches all videos uploaded by the current seller
final sellerVideosProvider = FutureProvider<List<VideoModel>>((ref) async {
  final shopId = await ref.watch(currentShopIdProvider.future);
  if (shopId == null) return [];

  final repo = ref.watch(videoRepositoryProvider);
  final result = await repo.getShopVideos(shopId, approvedOnly: false);

  if (result.isFailure) return [];
  return result.value!.data;
});

/// Fetches seller financial metrics for Earnings screen (Finding #6)
final sellerFinancialsProvider = FutureProvider.autoDispose<SellerFinancials?>((
  ref,
) async {
  final shopId = await ref.watch(currentShopIdProvider.future);
  if (shopId == null) return null;

  final repo = ref.watch(orderRepositoryProvider);
  final result = await repo.getSellerFinancials(shopId);
  if (result.isFailure) return null;
  return result.value;
});

/// Fetches seller analytics for Analytics screen (Finding #10)
final sellerAnalyticsProvider = FutureProvider.autoDispose<SellerAnalytics?>((
  ref,
) async {
  final shopId = await ref.watch(currentShopIdProvider.future);
  if (shopId == null) return null;

  final repo = ref.watch(orderRepositoryProvider);
  final result = await repo.getSellerAnalytics(shopId);
  if (result.isFailure) return null;
  return result.value;
});
