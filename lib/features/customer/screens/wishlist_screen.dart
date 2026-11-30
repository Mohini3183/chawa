import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../data/repositories/wishlist_repository.dart';
import '../../../data/models/product_model.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/chawa_empty_state.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C15 & C16: Wishlist and Followed Shops Screen (Apple HIG Polished)
/// Fully wired to Firestore for real-time saved items and followed shops.
class WishlistScreen extends ConsumerStatefulWidget {
  const WishlistScreen({super.key});

  @override
  ConsumerState<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends ConsumerState<WishlistScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsState = ref.watch(wishlistProductsProvider);
    final shopsState = ref.watch(followedShopsListProvider);

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight + 48),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                color: context.colors.background.withValues(alpha: 0.85),
                border: Border(
                  bottom: BorderSide(
                    color: context.colors.border.withValues(alpha: 0.5),
                    width: 0.5,
                  ),
                ),
              ),
              child: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                centerTitle: true,
                title: Text(
                  'Saved',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    letterSpacing: -0.4,
                    color: context.colors.textPrimary,
                  ),
                ),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(48),
                  child: Container(
                    height: 40,
                    margin: const EdgeInsets.only(
                      left: 16,
                      right: 16,
                      bottom: 8,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      labelColor: Colors.white,
                      unselectedLabelColor: context.colors.textSecondary,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      indicator: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        letterSpacing: -0.2,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                      onTap: (_) => HapticFeedback.selectionClick(),
                      tabs: const [
                        Tab(text: 'Products'),
                        Tab(text: 'Shops'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: TabBarView(
            controller: _tabController,
            children: [
              // Products Tab
              productsState.when(
                data: (products) {
                  if (products.isEmpty) {
                    return ChawaEmptyState(
                      icon: Icons.favorite_border_rounded,
                      title: 'Your wishlist is empty',
                      message:
                          'Explore products and tap the heart icon to save them for later.',
                      buttonText: 'Start Exploring',
                      onButtonPressed: () {
                        HapticFeedback.lightImpact();
                        context.go(RoutePaths.customerHome);
                      },
                    );
                  }
                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: products.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return _buildProductTile(context, product);
                    },
                  );
                },
                loading: () => const Center(
                  child: CupertinoActivityIndicator(radius: 14),
                ),
                error: (err, _) => Center(
                  child: Text(
                    'Error loading wishlist: $err',
                    style: TextStyle(color: context.colors.textSecondary),
                  ),
                ),
              ),

              // Shops Tab
              shopsState.when(
                data: (shops) {
                  if (shops.isEmpty) {
                    return ChawaEmptyState(
                      icon: Icons.storefront_rounded,
                      title: 'No followed shops',
                      message:
                          'Follow your favorite sellers to get updates on their new products.',
                      buttonText: 'Start Exploring',
                      onButtonPressed: () {
                        HapticFeedback.lightImpact();
                        context.go(RoutePaths.customerHome);
                      },
                    );
                  }
                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: shops.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final shop = shops[index];
                      return _buildShopTile(context, shop);
                    },
                  );
                },
                loading: () => const Center(
                  child: CupertinoActivityIndicator(radius: 14),
                ),
                error: (err, _) => Center(
                  child: Text(
                    'Error loading shops: $err',
                    style: TextStyle(color: context.colors.textSecondary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductTile(BuildContext context, ProductModel product) {
    final user = FirebaseAuth.instance.currentUser;
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.colors.border.withValues(alpha: 0.6),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.lightImpact();
          context.push(RoutePaths.productDetails(product.id));
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 76,
                  height: 76,
                  color: context.colors.surfaceVariant,
                  child: product.primaryImageUrl != null
                      ? AppImage(
                          product.primaryImageUrl!,
                          fit: BoxFit.cover,
                        )
                      : Icon(
                          Icons.image_not_supported_rounded,
                          color: context.colors.textTertiary,
                          size: 28,
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        letterSpacing: -0.2,
                        color: context.colors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '৳${product.finalPrice.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.destructive,
                  size: 22,
                ),
                tooltip: 'Remove from Wishlist',
                onPressed: () async {
                  HapticFeedback.lightImpact();
                  if (user != null) {
                    await ref
                        .read(wishlistRepositoryProvider)
                        .toggleWishlist(userId: user.uid, product: product);
                    if (context.mounted) {
                      ChawaSnackbar.show(
                        context,
                        message: 'Removed from wishlist',
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShopTile(BuildContext context, Map<String, dynamic> shop) {
    final shopId = shop['shopId'] ?? shop['id'] ?? '';
    final shopName = shop['name'] ?? 'Shop';
    final logoUrl = shop['logoUrl'] as String?;
    final user = FirebaseAuth.instance.currentUser;

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.colors.border.withValues(alpha: 0.6),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          context.push(RoutePaths.shopProfile(shopId));
        },
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 54,
                  height: 54,
                  color: AppColors.primary.withValues(alpha: 0.1),
                  child: (logoUrl != null && logoUrl.isNotEmpty)
                      ? AppImage(logoUrl, fit: BoxFit.cover)
                      : const Icon(
                          Icons.storefront_rounded,
                          color: AppColors.primary,
                          size: 24,
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shopName,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        letterSpacing: -0.3,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Tap to visit store',
                      style: TextStyle(
                        color: context.colors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: AppColors.destructive.withValues(alpha: 0.5),
                    width: 0.5,
                  ),
                  foregroundColor: AppColors.destructive,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  minimumSize: const Size(60, 34),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () async {
                  HapticFeedback.lightImpact();
                  if (user != null) {
                    await ref
                        .read(wishlistRepositoryProvider)
                        .toggleFollowShop(
                          userId: user.uid,
                          shopId: shopId,
                          shopName: shopName,
                        );
                    if (context.mounted) {
                      ChawaSnackbar.show(
                        context,
                        message: 'Unfollowed $shopName',
                      );
                    }
                  }
                },
                child: const Text(
                  'Unfollow',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
