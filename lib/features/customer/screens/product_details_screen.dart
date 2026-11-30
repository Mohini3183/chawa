import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/route_names.dart';
import 'package:flutter/services.dart';
import '../providers/product_details_provider.dart';
import '../providers/recently_viewed_provider.dart';
import '../providers/cart_providers.dart';
import '../providers/shop_profile_provider.dart';
import 'package:intl/intl.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/wishlist_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/video_model.dart';
import '../widgets/video_player_item.dart';
import '../../../core/widgets/app_image.dart';
import 'package:chawa/app/theme/chawa_colors.dart';
import '../../../core/widgets/chawa_ambient_background.dart';
import '../../../core/widgets/chawa_glass_card.dart';
import '../../../core/widgets/add_to_cart_animation.dart';
import '../../../app/theme/app_gradients.dart';


/// C11: Product Details Screen
class ProductDetailsScreen extends ConsumerWidget {
  final String productId;

  const ProductDetailsScreen({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productState = ref.watch(productDetailsProvider(productId));

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(RoutePaths.customerHome);
                    }
                  },
                ),
              ),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.flag_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    tooltip: 'Report Product',
                    onPressed: () {
                      final prod = productState.valueOrNull;
                      if (prod != null) {
                        _showReportProductSheet(context, ref, prod);
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.ios_share_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: 'https://chawa.app/products/$productId'));
                      ChawaSnackbar.show(context, message: 'Product link copied to clipboard!');
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: productState.when(
        data: (product) {
          final showcaseVideoUrl = (product.videoUrl != null && product.videoUrl!.isNotEmpty)
              ? product.videoUrl
              : null;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref.read(recentlyViewedProvider.notifier).recordView(product);
          });
          return ChawaAmbientBackground(
            type: ChawaAmbientType.emerald,
            child: SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                // Product Media Gallery (100% Picture-First with optional Watch Video pill)
                _ProductMediaGallery(
                  product: product,
                  videoUrl: showcaseVideoUrl,
                  onOpenFullscreenVideo: () {
                    if (showcaseVideoUrl != null && showcaseVideoUrl.isNotEmpty) {
                      _showVideoShowcaseModal(context, product, showcaseVideoUrl);
                    }
                  },
                ),

                // Info Section
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '৳${product.finalPrice}',
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                            ),
                          ),
                          if (product.hasDiscount) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.destructiveLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '-${product.discountPercentage}%',
                                style: const TextStyle(
                                  color: AppColors.destructive,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (product.hasDiscount) ...[
                        const SizedBox(height: 4),
                        Text(
                          '৳${product.price}',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                decoration: TextDecoration.lineThrough,
                                color: context.colors.textTertiary,
                              ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        product.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AppColors.ratingFilled,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            product.ratingAverage.toStringAsFixed(1),
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '(${product.ratingCount} reviews)',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: context.colors.textSecondary),
                          ),
                          const Spacer(),
                          Text(
                            '${product.salesCount} sold',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: context.colors.textSecondary),
                          ),
                        ],
                      ),

                      const Divider(height: 32),

                      // Shop Info Apple Inset Glass Card
                      ChawaGlassCard(
                        borderRadius: 16,
                        padding: const EdgeInsets.all(12),
                        onTap: () => context.push(
                          RoutePaths.shopProfile(product.shopId),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: context.colors.primarySurface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: context.colors.border.withValues(alpha: 0.5),
                                  width: 0.5,
                                ),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.storefront_rounded,
                                  color: AppColors.primary,
                                  size: 22,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Visit Store',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'View all products from this seller',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: context.colors.textSecondary,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              tooltip: 'Chat with Seller',
                              onPressed: () => _openChatWithSeller(context, ref, product),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: context.colors.textTertiary,
                              size: 20,
                            ),
                          ],
                        ),
                      ),

                      const Divider(height: 32),

                      // Description
                      Text(
                        'Description',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        product.description.isEmpty
                            ? 'No description available.'
                            : product.description,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: context.colors.textSecondary,
                          height: 1.5,
                        ),
                      ),

                      const Divider(height: 32),

                      // Reviews Section
                      Text(
                        'Customer Reviews (${product.ratingCount})',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      ref
                          .watch(productReviewsProvider(productId))
                          .when(
                            data: (reviews) {
                              if (reviews.isEmpty) {
                                return ChawaGlassCard(
                                  borderRadius: 14,
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  child: Text(
                                    'No reviews yet. Be the first to review after ordering!',
                                    style: TextStyle(
                                      color: context.colors.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                );
                              }
                              return Column(
                                children: reviews
                                    .take(5)
                                    .map(
                                      (rev) => ChawaGlassCard(
                                        borderRadius: 14,
                                        margin: const EdgeInsets.only(
                                          bottom: 12,
                                        ),
                                        padding: const EdgeInsets.all(
                                          AppSpacing.md,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  rev.customerSnapshot['name'] ??
                                                      'Chawa Customer',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                                Row(
                                                  children: List.generate(
                                                    5,
                                                    (idx) => Icon(
                                                      idx < rev.rating
                                                          ? Icons.star_rounded
                                                          : Icons.star_outline_rounded,
                                                      color: AppColors.ratingFilled,
                                                      size: 14,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (rev.comment != null &&
                                                rev.comment!.isNotEmpty) ...[
                                              const SizedBox(height: 6),
                                              Text(
                                                rev.comment!,
                                                style: TextStyle(
                                                  color:
                                                      context.colors.textSecondary,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                            const SizedBox(height: 4),
                                            Text(
                                              DateFormat.yMMMd().format(
                                                rev.createdAt,
                                              ),
                                              style: TextStyle(
                                                color: context.colors.textTertiary,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                    .toList(),
                              );
                            },
                            loading: () => const Center(
                              child: Padding(
                                padding: EdgeInsets.all(8.0),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                            error: (err, stack) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0),
                              child: Row(
                                children: [
                                  Text(
                                    'Could not load reviews',
                                    style: TextStyle(
                                      color: context.colors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: () => ref.invalidate(
                                      productReviewsProvider(productId),
                                    ),
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                          ),

                      const SizedBox(height: 100), // Bottom padding for FAB
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  },
        loading: () => const Center(
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.destructive,
                  size: 48,
                ),
                const SizedBox(height: 16),
                Text(
                  'Unable to load product',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  err.toString(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.colors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => ref.invalidate(productDetailsProvider(productId)),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Try Again'),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: productState.whenOrNull(
        data: (product) {
          final isSaved =
              ref.watch(wishlistIdsProvider).valueOrNull?.contains(product.id) ==
              true;
          return ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: context.colors.surface.withValues(alpha: 0.88),
                  border: Border(
                    top: BorderSide(
                      color: context.colors.border.withValues(alpha: 0.5),
                      width: 0.5,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Center(
                    widthFactor: 1.0,
                    heightFactor: 1.0,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 700),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            // Wishlist Button
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: context.colors.surfaceVariant,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: context.colors.border.withValues(alpha: 0.5),
                                  width: 0.5,
                                ),
                              ),
                              child: IconButton(
                                icon: Icon(
                                  isSaved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  color: isSaved
                                      ? AppColors.destructive
                                      : context.colors.textSecondary,
                                  size: 20,
                                ),
                                tooltip: 'Wishlist',
                                onPressed: () async {
                                  final user = FirebaseAuth.instance.currentUser;
                                  if (user == null || user.isAnonymous) {
                                    context.go(RoutePaths.welcome);
                                    return;
                                  }
                                  await ref
                                      .read(wishlistRepositoryProvider)
                                      .toggleWishlist(userId: user.uid, product: product);
                                  if (context.mounted) {
                                    ChawaSnackbar.show(
                                      context,
                                      message: isSaved
                                          ? 'Removed from wishlist'
                                          : 'Added to wishlist',
                                      type: isSaved ? SnackbarType.info : SnackbarType.success,
                                    );
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Chat with Seller Button
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: context.colors.surfaceVariant,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: context.colors.border.withValues(alpha: 0.5),
                                  width: 0.5,
                                ),
                              ),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                tooltip: 'Chat with Seller',
                                onPressed: () => _openChatWithSeller(context, ref, product),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Add to Bag Button
                            Expanded(
                              child: SizedBox(
                                height: 48,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: context.colors.surfaceVariant.withValues(alpha: 0.6),
                                    foregroundColor: context.colors.textPrimary,
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    side: BorderSide(
                                      color: context.colors.border.withValues(alpha: 0.6),
                                      width: 0.5,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: () =>
                                      _addToCart(context, ref, product, goToCart: false),
                                  child: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Add to Bag',
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Buy Now Button
                            Expanded(
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  gradient: AppGradients.emeraldButton,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(alpha: 0.35),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => _addToCart(
                                      context,
                                      ref,
                                      product,
                                      goToCart: true,
                                      buyNow: true,
                                    ),
                                    child: const Center(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          'Buy Now',
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _addToCart(
    BuildContext context,
    WidgetRef ref,
    ProductModel product, {
    required bool goToCart,
    bool buyNow = false,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      context.go(RoutePaths.welcome);
      return;
    }
    try {
      if (buyNow) {
        await ref.read(cartProvider.notifier).clearCart();
      }
      await ref.read(cartProvider.notifier).addItem(product);
      HapticFeedback.lightImpact();
      if (context.mounted) {
        if (!buyNow) { AddToCartAnimator.fly(context, ref: ref, imageUrl: product.primaryImageUrl);

        }
        if (buyNow) {
          context.push(RoutePaths.customerCheckout);
        } else if (goToCart) {

          context.go(RoutePaths.customerCart);
        } else {
          ChawaSnackbar.show(
            context,
            message: 'Added to bag',
            type: SnackbarType.success,
          );
        }
      }
    } catch (e) {
      if (e.toString().contains('DIFFERENT_SHOP')) {
        if (context.mounted) {
          showModalBottomSheet(
            context: context,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (sheetContext) => Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Start a new shopping bag?',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Your bag contains items from another store. You can only order from one store at a time.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.colors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.destructive,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () async {
                      Navigator.pop(sheetContext);
                      await ref.read(cartProvider.notifier).clearCart();
                      await ref.read(cartProvider.notifier).addItem(product);
                      if (context.mounted) {
                        if (!buyNow) { AddToCartAnimator.fly(context, ref: ref, imageUrl: product.primaryImageUrl);

        }
        if (buyNow) {
                          context.push(RoutePaths.customerCheckout);
                        } else {
                          ChawaSnackbar.show(context, message: 'Bag cleared and item added', type: SnackbarType.success);}
                      }
                    },
                    child: const Text(
                      'Clear Bag & Add',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          );
        }
      } else {
        if (context.mounted) {
          ChawaSnackbar.show(context, message: 'Failed to add to bag: $e', type: SnackbarType.error);
        }
      }
    }
  }

  Future<void> _openChatWithSeller(
    BuildContext context,
    WidgetRef ref,
    ProductModel product,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      context.go(RoutePaths.welcome);
      return;
    }

    // Resolve shop details if available
    final shopAsync = ref.read(shopProfileProvider(product.shopId));
    final shop = shopAsync.valueOrNull;

    final sellerUid = product.sellerUid.isNotEmpty
        ? product.sellerUid
        : (shop?.ownerUid ?? product.shopId);

    if (user.uid == sellerUid) {
      ChawaSnackbar.show(
        context,
        message: 'You own this shop! You cannot message yourself.',
        type: SnackbarType.info,
      );
      return;
    }

    final shopName = (shop != null && shop.name.isNotEmpty)
        ? shop.name
        : 'Seller';

    final chatRepo = ref.read(chatRepositoryProvider);
    final result = await chatRepo.createOrGetThreadWithContext(
      currentUserId: user.uid,
      currentUserName: user.displayName ?? 'Customer',
      currentUserRole: 'customer',
      otherUserId: sellerUid,
      otherUserName: shopName,
      otherUserRole: 'seller',
      otherUserPhone: shop?.publicPhone ?? '',
      contextType: 'product_inquiry',
      contextId: product.id,
      contextMetadata: {
        'productId': product.id,
        'title': product.name,
        'price': product.finalPrice,
        'imageUrl': product.primaryImageUrl ??
            (product.imageAssetIds.isNotEmpty ? product.imageAssetIds.first : null),
        'shopId': product.shopId,
        'shopName': shopName,
      },
    );

    if (result.isSuccess && context.mounted) {
      context.push('/chat/${result.value}');
    } else if (context.mounted) {
      ChawaSnackbar.show(
        context,
        message: 'Could not open chat: ${result.error}',
        type: SnackbarType.error,
      );
    }
  }

  void _showVideoShowcaseModal(BuildContext context, ProductModel product, String videoUrl) {
    if (videoUrl.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 360,
          height: 620,
          child: Stack(
            fit: StackFit.expand,
            children: [
              VideoPlayerItem(
                video: VideoModel(
                  id: 'prod_${product.id}',
                  shopId: product.shopId,
                  productId: product.id,
                  videoUrl: videoUrl,
                  thumbnailUrl: product.primaryImageUrl ?? '',
                  caption: product.name,
                  sellerUid: product.sellerUid,
                  createdAt: DateTime.now(),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReportProductSheet(
    BuildContext context,
    WidgetRef ref,
    ProductModel product,
  ) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Sign in Required'),
          content: const Text(
            'Please sign in to report this product to our moderation team.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.push(RoutePaths.welcome);
              },
              child: const Text('Sign In'),
            ),
          ],
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Report Product',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Help us keep Chawa verified and safe.',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ...[
                'Counterfeit / Replica product',
                'Misleading price or description',
                'Inappropriate / Offensive item',
                'Suspected fraud or scam',
                'Prohibited or restricted goods',
                'Other safety concern',
              ].map(
                (reason) => ListTile(
                  title: Text(reason, style: const TextStyle(fontSize: 14)),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final repo = ref.read(productRepositoryProvider);
                    final res = await repo.reportProduct(
                      userId: user.uid,
                      productId: product.id,
                      reason: reason,
                    );
                    if (context.mounted) {
                      if (res.isSuccess) {
                        ChawaSnackbar.show(
                          context,
                          message:
                              'Thank you. Your report has been submitted to moderation.',
                          type: SnackbarType.success,
                        );
                      } else {
                        ChawaSnackbar.show(
                          context,
                          message: res.error ?? 'Failed to submit report',
                          type: SnackbarType.error,
                        );
                      }
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Product Media Gallery Widget: Integrates product demonstration video together with product pictures.
class _ProductMediaGallery extends StatefulWidget {
  final ProductModel product;
  final String? videoUrl;
  final VoidCallback onOpenFullscreenVideo;

  const _ProductMediaGallery({
    required this.product,
    required this.videoUrl,
    required this.onOpenFullscreenVideo,
  });

  @override
  State<_ProductMediaGallery> createState() => _ProductMediaGalleryState();
}

class _ProductMediaGalleryState extends State<_ProductMediaGallery> {
  late final PageController _pageController;
  int _currentIndex = 0;

  bool get _hasVideo => widget.videoUrl != null && widget.videoUrl!.isNotEmpty;

  List<String> get _imageUrls {
    final list = <String>[];
    if (widget.product.primaryImageUrl != null &&
        widget.product.primaryImageUrl!.isNotEmpty) {
      list.add(widget.product.primaryImageUrl!);
    }
    for (final img in widget.product.imageAssetIds) {
      if (img.isNotEmpty && !list.contains(img)) {
        list.add(img);
      }
    }
    return list;
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = _imageUrls;
    final totalImages = images.isEmpty ? 1 : images.length;

    return AspectRatio(
      aspectRatio: 1.05,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Swipeable Product Pictures (100% Picture-First)
          PageView.builder(
            controller: _pageController,
            itemCount: totalImages,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            itemBuilder: (context, index) {
              final url = (images.isNotEmpty && index < images.length)
                  ? images[index]
                  : widget.product.primaryImageUrl;

              return Container(
                width: double.infinity,
                color: context.colors.primarySurface,
                child: url != null && url.isNotEmpty
                    ? Hero(
                        tag: index == 0
                            ? 'product_image_${widget.product.id}'
                            : 'prod_img_${widget.product.id}_$index',
                        child: AppImage(
                          url,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Center(
                        child: Icon(
                          Icons.image_not_supported_rounded,
                          size: 64,
                          color: context.colors.textTertiary,
                        ),
                      ),
              );
            },
          ),

          // 2. Subtle Photo Count Badge (e.g. "1/3") - only if multiple photos
          if (totalImages > 1)
            Positioned(
              top: 50,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_currentIndex + 1}/$totalImages',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

          // 3. Bottom Minimal Dots Indicator - only if multiple photos
          if (totalImages > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(totalImages, (idx) {
                  final isSelected = _currentIndex == idx;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: isSelected ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : Colors.white.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ),

          // 4. Optional "Watch Video" Pill in bottom corner (ONLY if product has a video)
          if (_hasVideo)
            Positioned(
              bottom: 14,
              right: 14,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: widget.onOpenFullscreenVideo,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.4),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_circle_fill_rounded,
                          color: AppColors.primary,
                          size: 16,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Watch Video',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}


