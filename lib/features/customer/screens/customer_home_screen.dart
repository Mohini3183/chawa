import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/app_spacing.dart';

import '../../../app/theme/app_colors.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/models/product_model.dart';
import '../providers/home_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../data/repositories/wishlist_repository.dart';
import '../../../core/widgets/chawa_skeleton.dart';
import '../../../core/widgets/app_image.dart';
import 'package:flutter/services.dart';


import '../widgets/flash_deals_widget.dart';
import '../widgets/hero_banner_carousel.dart';
import '../widgets/dynamic_greeting_banner.dart';
import '../widgets/story_highlights_section.dart';


import '../providers/recently_viewed_provider.dart';
import '../providers/video_feed_provider.dart';
import '../../../data/models/video_model.dart';
import '../../notifications/screens/notifications_screen.dart';
import 'package:chawa/app/theme/chawa_colors.dart';
import '../../../core/utils/category_icon_helper.dart';
import '../../../core/widgets/chawa_ambient_background.dart';
import '../../../core/widgets/chawa_glass_card.dart';


/// C6: Customer Home Screen (anchor screen)
class CustomerHomeScreen extends ConsumerWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    final recentlyViewed = ref.watch(recentlyViewedProvider);
    final unreadNotifs = ref.watch(unreadNotificationsCountProvider);

    final screenWidth = MediaQuery.of(context).size.width;
    const maxContentWidth = 1200.0;
    final horizontalPadding = screenWidth > maxContentWidth
        ? (screenWidth - maxContentWidth) / 2 + AppSpacing.lg
        : AppSpacing.lg.toDouble();
    final crossAxisCount = screenWidth >= 1200
        ? 5
        : screenWidth >= 900
            ? 4
            : screenWidth >= 600
                ? 3
                : 2;
    final childAspectRatio = screenWidth >= 900 ? 0.62 : 0.55;

    return Scaffold(
      backgroundColor: context.colors.background,
      body: ChawaAmbientBackground(
        type: ChawaAmbientType.emerald,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(homeCategoriesProvider);
            ref.invalidate(homeShopsProvider);
            ref.invalidate(homeProductsProvider);
          },
          child: CustomScrollView(
            slivers: [
              // Top App Bar with User Profile Picture & Notification Bell
              SliverAppBar(
                floating: true,
                pinned: true,
                toolbarHeight: 64,
                backgroundColor: context.colors.surface.withValues(alpha: 0.85),
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                titleSpacing: horizontalPadding,
              title: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.colors.surfaceVariant,
                    ),
                    child: ClipOval(
                      child: user?.photoURL != null && user!.photoURL!.isNotEmpty
                          ? AppImage(
                              user.photoURL!,
                              fit: BoxFit.cover,
                              errorWidget: _buildAvatarFallback(user),
                            )
                          : _buildAvatarFallback(user),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Chawa',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: context.colors.textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.verified_rounded,
                              color: AppColors.primary,
                              size: 16,
                            ),
                          ],
                        ),
                        Text(
                          user?.displayName?.isNotEmpty == true
                              ? 'Hello, ${user!.displayName!}'
                              : (user != null && !user.isAnonymous
                                  ? 'Welcome back'
                                  : 'Discover authentic brands'),
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.textSecondary,
                            fontWeight: FontWeight.w400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.favorite_border_rounded,
                      color: context.colors.textPrimary,
                      size: 22,
                    ),
                    tooltip: 'Wishlist',
                    onPressed: () => context.push(RoutePaths.customerWishlist),
                  ),
                  IconButton(
                    icon: Badge(
                      isLabelVisible: unreadNotifs > 0,
                      backgroundColor: AppColors.primary,
                      label: Text(
                        '$unreadNotifs',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
                      ),
                      child: Icon(
                        Icons.notifications_none_rounded,
                        color: context.colors.textPrimary,
                        size: 22,
                      ),
                    ),
                    tooltip: 'Notifications',
                    onPressed: () => context.push(RoutePaths.customerNotifications),
                  ),
                ],
              ),
            ),
            // SliverToBoxAdapter for Search Bar (Zero Overflow Guarantee!)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  6,
                  horizontalPadding,
                  12,
                ),
                child: GestureDetector(
                  onTap: () => context.go(RoutePaths.customerSearch),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: context.colors.inputFill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: context.colors.isDarkMode
                            ? Colors.white.withValues(alpha: 0.12)
                            : context.colors.border.withValues(alpha: 0.6),
                        width: 0.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: context.colors.isDarkMode ? 0.2 : 0.03,
                          ),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          color: context.colors.textTertiary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Search products, verified brands & shops...',
                            style: TextStyle(
                              color: context.colors.textTertiary,
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            context.push(RoutePaths.customerAiSearch);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4.5,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF6366F1),
                                  Color(0xFF8B5CF6),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF6366F1).withValues(alpha: 0.25),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome,
                                  color: Colors.white,
                                  size: 11,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'AI Search',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Content sections
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),

                    // Hero Promotional Carousel
                    // Time-of-Day Dynamic Greeting & Theme Accent Pill
                    DynamicGreetingBanner(userName: user?.displayName),
                    const SizedBox(height: 14),

                    // Instagram-style Circular Story Highlights
                    const StoryHighlightsSection(),
                    const SizedBox(height: 14),

                    // Hero Promotional Carousel
                    const HeroBannerCarousel(),

                    const SizedBox(height: AppSpacing.sectionGap),

                    // Flash Deals
                    const FlashDealsWidget(),

                    const SizedBox(height: AppSpacing.sectionGap),

                    // Shoppable Product Reels
                    const _ShoppableReelsSection(),

                    const SizedBox(height: AppSpacing.sectionGap),

                    if (recentlyViewed.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'Recently Viewed',
                        seeAll: false,
                        onSeeAll: () {},
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 155,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: recentlyViewed.length,
                          separatorBuilder: (context, _) =>
                              const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final item = recentlyViewed[index];
                            return _RecentlyViewedCard(item: item);
                          },
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sectionGap),
                    ],

                    // Categories
                    _SectionHeader(
                      title: 'Categories',
                      seeAll: true,
                      onSeeAll: () =>
                          context.push(RoutePaths.customerCategories),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 90,
                      child: ref
                          .watch(homeCategoriesProvider)
                          .when(
                            data: (categories) => ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: categories.length,
                              separatorBuilder: (context, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                return _CategoryCard(
                                  category: categories[index],
                                );
                              },
                            ),
                            loading: () => ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: 5,
                              separatorBuilder: (context, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                return const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ChawaSkeleton(
                                      width: 60,
                                      height: 60,
                                      borderRadius: 30,
                                    ),
                                    SizedBox(height: 8),
                                    ChawaSkeleton(
                                      width: 50,
                                      height: 12,
                                      borderRadius: 4,
                                    ),
                                  ],
                                );
                              },
                            ),
                            error: (err, stack) => const Center(
                              child: Text(
                                'Failed to load categories',
                                style: TextStyle(color: AppColors.destructive),
                              ),
                            ),
                          ),
                    ),

                    const SizedBox(height: AppSpacing.sectionGap),

                    // Verified Shops
                    _SectionHeader(
                      title: 'Verified Shops',
                      seeAll: true,
                      onSeeAll: () =>
                          context.push(RoutePaths.customerVerifiedShops),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 160,
                      child: ref
                          .watch(homeShopsProvider)
                          .when(
                            data: (shops) => ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: shops.length,
                              separatorBuilder: (context, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                return _ShopCard(shop: shops[index]);
                              },
                            ),
                            loading: () => ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: 3,
                              separatorBuilder: (context, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                return const ChawaSkeleton(
                                  width: 240,
                                  height: 160,
                                  borderRadius: 16,
                                );
                              },
                            ),
                            error: (err, stack) => const Center(
                              child: Text(
                                'Failed to load shops',
                                style: TextStyle(color: AppColors.destructive),
                              ),
                            ),
                          ),
                    ),

                    const SizedBox(height: AppSpacing.sectionGap),

                    // Popular Products
                    _SectionHeader(
                      title: 'Popular Products',
                      seeAll: true,
                      onSeeAll: () =>
                          context.push(RoutePaths.customerProductList),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            // Product grid
            ref
                .watch(homeProductsProvider)
                .when(
                  data: (products) => SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) =>
                            _ProductCard(product: products[index]),
                        childCount: products.length,
                      ),
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: childAspectRatio,
                          ),
                    ),
                  ),
                  loading: () => SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ChawaSkeleton(
                              width: double.infinity,
                              height: 160,
                              borderRadius: 12,
                            ),
                            SizedBox(height: 8),
                            ChawaSkeleton(
                              width: 100,
                              height: 14,
                              borderRadius: 4,
                            ),
                            SizedBox(height: 4),
                            ChawaSkeleton(
                              width: 60,
                              height: 14,
                              borderRadius: 4,
                            ),
                          ],
                        ),
                        childCount: crossAxisCount * 2,
                      ),
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: childAspectRatio,
                          ),
                    ),
                  ),
                  error: (err, stack) => const SliverToBoxAdapter(
                    child: Center(
                      child: Text(
                        'Failed to load products',
                        style: TextStyle(color: AppColors.destructive),
                      ),
                    ),
                  ),
                ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildAvatarFallback(User? user) {
    final name = user?.displayName ?? '';
    final initial = name.isNotEmpty
        ? name[0].toUpperCase()
        : (user != null && !user.isAnonymous ? 'U' : '⚡');
    return Center(
      child: Text(
        initial,
        style: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w900,
          fontSize: 16,
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final bool seeAll;
  final VoidCallback? onSeeAll;

  const _SectionHeader({
    required this.title,
    this.seeAll = false,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
        if (seeAll)
          TextButton(
            onPressed:
                onSeeAll ?? () => context.push(RoutePaths.customerProductList),
            child: const Text('See All'),
          ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final CategoryModel category;
  const _CategoryCard({required this.category});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push(
          '${RoutePaths.customerProductList}?categoryId=${category.id}&categoryName=${Uri.encodeComponent(category.nameEn)}',
        ),
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: 76,
          child: Column(
            children: [
              CategoryIconHelper.buildIconWidget(
                context: context,
                category: category,
                containerSize: 60,
                size: 28,
                borderRadius: BorderRadius.circular(16),
              ),
              const SizedBox(height: 8),
              Text(
                category.nameEn,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.colors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopCard extends StatelessWidget {
  final ShopModel shop;
  const _ShopCard({required this.shop});

  @override
  Widget build(BuildContext context) {
    return ChawaGlassCard(
      borderRadius: 18,
      padding: EdgeInsets.zero,
      onTap: () => context.push(RoutePaths.shopProfile(shop.id)),
      child: SizedBox(
        width: 210,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover
              Container(
                height: 85,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      context.colors.primarySurface,
                      context.colors.surfaceVariant,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(17),
                  ),
                  image:
                      shop.coverUrl != null && shop.coverUrl!.startsWith('http')
                      ? DecorationImage(
                          image: appImageProvider(shop.coverUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: Stack(
                  children: [
                    if (shop.coverUrl == null ||
                        !shop.coverUrl!.startsWith('http'))
                      Center(
                        child: Icon(
                          Icons.storefront_rounded,
                          color: AppColors.primary.withValues(alpha: 0.7),
                          size: 36,
                        ),
                      ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: context.colors.verifiedBadge.withValues(alpha: 0.8),
                            width: 0.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              color: context.colors.verifiedBadge,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'VERIFIED',
                              style: TextStyle(
                                color: context.colors.verifiedBadge,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            shop.name.isNotEmpty
                                ? shop.name
                                : 'Chawa Verified Store',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: context.colors.textPrimary,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (shop.isVerified) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.verified_rounded,
                            color: context.colors.verifiedBadge,
                            size: 16,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.ratingFilled,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          shop.ratingAverage.toStringAsFixed(1),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: context.colors.textPrimary,
                              ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '(${shop.ratingCount})',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: context.colors.textTertiary),
                        ),
                        const Spacer(),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Visit',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }
}

class _ProductCard extends ConsumerWidget {
  final ProductModel product;
  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSaved =
        ref.watch(wishlistIdsProvider).valueOrNull?.contains(product.id) == true;
    return ChawaGlassCard(
      borderRadius: 18,
      padding: EdgeInsets.zero,
      onTap: () {
        context.push(RoutePaths.productDetails(product.id));
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product image
            Expanded(
              flex: 3,
              child: Container(
                decoration: BoxDecoration(
                  color: context.colors.surfaceVariant,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(17),
                  ),
                  image: (product.primaryImageUrl != null &&
                          product.primaryImageUrl!.isNotEmpty)
                      ? DecorationImage(
                          image: appImageProvider(
                            product.primaryImageUrl!,
                          ),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: Stack(
                  children: [
                    if (product.primaryImageUrl == null ||
                        product.primaryImageUrl!.isEmpty)
                      Center(
                        child: Icon(
                          Icons.shopping_bag_rounded,
                          color: context.colors.textTertiary,
                          size: 36,
                        ),
                      ),
                    // Wishlist button
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () async {
                            final user = FirebaseAuth.instance.currentUser;
                            if (user == null || user.isAnonymous) {
                              context.go(RoutePaths.welcome);
                              return;
                            }
                            await ref
                                .read(wishlistRepositoryProvider)
                                .toggleWishlist(
                                  userId: user.uid,
                                  product: product,
                                );
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.28),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isSaved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              size: 16,
                              color: isSaved
                                  ? const Color(0xFFFF2D55)
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Product info
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: context.colors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '৳${product.finalPrice}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        if (product.hasDiscount) ...[
                          const SizedBox(width: 4),
                          Text(
                            '৳${product.price}',
                            style: TextStyle(
                              decoration: TextDecoration.lineThrough,
                              color: context.colors.textTertiary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.ratingFilled,
                          size: 12,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          product.ratingAverage.toStringAsFixed(1),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        const Spacer(),
                        // If shop is verified, show badge. We don't have shop verification on product directly,
                        // but typically we'd look it up or add a field. For now, leave empty or check product's shop details.
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
  }
}

class _RecentlyViewedCard extends StatelessWidget {
  final RecentlyViewedItem item;

  const _RecentlyViewedCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return ChawaGlassCard(
      borderRadius: 14,
      padding: EdgeInsets.zero,
      onTap: () {
        HapticFeedback.lightImpact();
        context.push(RoutePaths.productDetails(item.id));
      },
      child: SizedBox(
        width: 110,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              child: SizedBox(
                height: 95,
                width: double.infinity,
                child: item.imageUrl.isNotEmpty
                    ? AppImage(
                        item.imageUrl,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: context.colors.surfaceVariant,
                        child: Icon(Icons.inventory_2, color: context.colors.textTertiary),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '৳${item.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShoppableReelsSection extends ConsumerWidget {
  const _ShoppableReelsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final videoState = ref.watch(globalVideoFeedProvider);

    return videoState.when(
      data: (videos) {
        if (videos.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(
              title: 'Shoppable Video Reels',
              seeAll: true,
              onSeeAll: () => context.push(RoutePaths.customerVideoFeed),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: videos.length,
                separatorBuilder: (context, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final video = videos[index];
                  return _ReelPreviewCard(video: video);
                },
              ),
            ),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (err, stack) => const SizedBox.shrink(),
    );
  }
}

class _ReelPreviewCard extends StatelessWidget {
  final VideoModel video;

  const _ReelPreviewCard({required this.video});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push(RoutePaths.customerVideoFeed),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 130,
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: context.colors.border.withValues(alpha: 0.5),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Video thumbnail background
                AppImage(
                  video.thumbnailUrl,
                  fit: BoxFit.cover,
                  errorWidget: Container(
                    color: Colors.black87,
                    child: const Icon(Icons.videocam_off_outlined,
                        color: Colors.white54),
                  ),
                ),
                // Gradient scrim for text legibility
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.85),
                      ],
                      stops: const [0.0, 0.4, 1.0],
                    ),
                  ),
                ),
                // Top reel badge
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 0.5,
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 13,
                        ),
                        SizedBox(width: 2),
                        Text(
                          'REEL',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Bottom details
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        video.caption.isNotEmpty
                            ? video.caption
                            : 'Shoppable Reel',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                          shadows: [
                            Shadow(color: Colors.black87, blurRadius: 4),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.favorite_rounded,
                            color: Colors.white70,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${video.likesCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.white70,
                            size: 10,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

