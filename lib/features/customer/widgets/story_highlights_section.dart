import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/chawa_confetti.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/promotion_model.dart';
import '../../../data/repositories/promotion_repository.dart';
import '../providers/home_providers.dart';
import 'scratch_card_reward_widget.dart';

class StoryHighlightItem {
  final String id;
  final String title;
  final String banglaSubtitle;
  final String badgeText;
  final IconData icon;
  final List<Color> ringGradient;
  final ProductModel? featuredProduct;
  final String? promoCode;
  final String? promoSubtitle;

  const StoryHighlightItem({
    required this.id,
    required this.title,
    required this.banglaSubtitle,
    required this.badgeText,
    required this.icon,
    required this.ringGradient,
    this.featuredProduct,
    this.promoCode,
    this.promoSubtitle,
  });

  static List<StoryHighlightItem> buildHighlights(
    List<ProductModel> products, {
    List<PromotionModel> promotions = const [],
  }) {
    final discounted = products.where((p) => p.hasDiscount).toList();
    final featured = products
        .where((p) => p.ratingAverage >= 4.0 || p.salesCount > 0)
        .toList();

    ProductModel? pickAt(List<ProductModel> pool, int fallbackIndex) {
      if (pool.isNotEmpty) return pool.first;
      if (products.length > fallbackIndex) return products[fallbackIndex];
      if (products.isNotEmpty) return products.first;
      return null;
    }

    final customStoryPromos = promotions
        .where((p) => p.status == PromotionStatus.active && p.isStoryHighlight)
        .take(3)
        .map(
          (p) {
            final sellerProducts = p.ownerType == 'seller'
                ? products.where((prod) => prod.shopId == p.ownerId).toList()
                : const <ProductModel>[];
            return StoryHighlightItem(
              id: 'promo_${p.id}',
              title: p.title,
              banglaSubtitle: p.ownerType == 'seller'
                  ? 'শপ স্পেশাল অফার'
                  : 'অফিশিয়াল ক্যাম্পেইন',
              badgeText: p.couponCode != null ? 'CODE: ${p.couponCode}' : 'LIVE OFFER',
              icon: Icons.celebration_rounded,
              ringGradient: const [Color(0xFFEC4899), Color(0xFFF59E0B)],
              featuredProduct: sellerProducts.isNotEmpty
                  ? sellerProducts.first
                  : pickAt(discounted, 0),
              promoCode: p.couponCode,
              promoSubtitle: p.subtitle,
            );
          },
        )
        .toList();

    return [
      ...customStoryPromos,
      StoryHighlightItem(
        id: 'todays_special',
        title: "Today's Special",
        banglaSubtitle: 'আজকের স্পেশাল',
        badgeText: 'SPOTLIGHT',
        icon: Icons.local_fire_department_rounded,
        ringGradient: const [Color(0xFFF59E0B), Color(0xFFEF4444)],
        featuredProduct: pickAt(featured, 0),
      ),
      StoryHighlightItem(
        id: 'discount_offers',
        title: 'Discount Offers',
        banglaSubtitle: 'মেগা ডিসকাউন্ট',
        badgeText: 'SAVE BIG',
        icon: Icons.discount_rounded,
        ringGradient: const [Color(0xFF10B981), Color(0xFF059669)],
        featuredProduct: pickAt(discounted, 1),
      ),
      StoryHighlightItem(
        id: 'trending_now',
        title: 'Trending Now',
        banglaSubtitle: 'সেরা ট্রেন্ডিং',
        badgeText: 'HOT PICK',
        icon: Icons.trending_up_rounded,
        ringGradient: const [Color(0xFF8B5CF6), Color(0xFFEC4899)],
        featuredProduct: pickAt(products, 2),
      ),
      StoryHighlightItem(
        id: 'new_arrivals',
        title: 'New Arrivals',
        banglaSubtitle: 'নতুন কালেকশন',
        badgeText: 'JUST IN',
        icon: Icons.new_releases_rounded,
        ringGradient: const [Color(0xFF3B82F6), Color(0xFF06B6D4)],
        featuredProduct: pickAt(products.reversed.toList(), 3),
      ),
      StoryHighlightItem(
        id: 'verified_picks',
        title: 'Verified Picks',
        banglaSubtitle: 'ভেরিফায়েড শপ',
        badgeText: '100% AUTHENTIC',
        icon: Icons.verified_rounded,
        ringGradient: const [Color(0xFF059669), Color(0xFF3B82F6)],
        featuredProduct: pickAt(products, 4),
      ),
    ];
  }
}

/// Feature #3: Instagram-style Circular Story Highlights on the Home Screen.
/// Uses already-loaded products from `homeProductsProvider` + Admin/Seller `activeCustomerPromotionsProvider`.
class StoryHighlightsSection extends ConsumerStatefulWidget {
  const StoryHighlightsSection({super.key});

  @override
  ConsumerState<StoryHighlightsSection> createState() =>
      _StoryHighlightsSectionState();
}

class _StoryHighlightsSectionState
    extends ConsumerState<StoryHighlightsSection> {
  final Set<String> _viewedStoryIds = {};

  void _openStoryModal(
    BuildContext context,
    List<StoryHighlightItem> stories,
    int initialIndex,
  ) {
    SoundService.playTap(ref);
    setState(() {
      _viewedStoryIds.add(stories[initialIndex].id);
    });

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close Story',
      barrierColor: Colors.black.withValues(alpha: 0.88),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, anim1, anim2) {
        return _StoryHighlightViewerModal(
          stories: stories,
          initialIndex: initialIndex,
          onStoryViewed: (id) {
            if (mounted) {
              setState(() => _viewedStoryIds.add(id));
            }
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(homeProductsProvider);
    final promosAsync = ref.watch(activeCustomerPromotionsProvider);
    final products = productsAsync.valueOrNull ?? const <ProductModel>[];
    final promos = promosAsync.valueOrNull ?? const <PromotionModel>[];
    final stories = StoryHighlightItem.buildHighlights(
      products,
      promotions: promos,
    );

    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: stories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final story = stories[index];
          final isViewed = _viewedStoryIds.contains(story.id);
          final imageUrl = story.featuredProduct?.primaryImageUrl;

          return GestureDetector(
            key: Key('story_highlight_${story.id}'),
            onTap: () => _openStoryModal(context, stories, index),
            child: SizedBox(
              width: 76,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isViewed
                          ? LinearGradient(
                              colors: [
                                Colors.grey.withValues(alpha: 0.45),
                                Colors.grey.withValues(alpha: 0.25),
                              ],
                            )
                          : LinearGradient(
                              colors: story.ringGradient,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                      boxShadow: isViewed
                          ? null
                          : [
                              BoxShadow(
                                color: story.ringGradient.first
                                    .withValues(alpha: 0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.colors.surface,
                      ),
                      child: ClipOval(
                        child: imageUrl != null && imageUrl.isNotEmpty
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  AppImage(
                                    imageUrl,
                                    fit: BoxFit.cover,
                                  ),
                                  Container(
                                    color: Colors.black.withValues(alpha: 0.18),
                                  ),
                                  Center(
                                    child: Icon(
                                      story.icon,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              )
                            : Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: story.ringGradient,
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: Icon(
                                  story.icon,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    story.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isViewed ? FontWeight.w500 : FontWeight.w700,
                      color: isViewed
                          ? context.colors.textSecondary
                          : context.colors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StoryHighlightViewerModal extends ConsumerStatefulWidget {
  final List<StoryHighlightItem> stories;
  final int initialIndex;
  final ValueChanged<String> onStoryViewed;

  const _StoryHighlightViewerModal({
    required this.stories,
    required this.initialIndex,
    required this.onStoryViewed,
  });

  @override
  ConsumerState<_StoryHighlightViewerModal> createState() =>
      _StoryHighlightViewerModalState();
}

class _StoryHighlightViewerModalState
    extends ConsumerState<_StoryHighlightViewerModal> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextStory() {
    if (_currentIndex < widget.stories.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  void _prevStory() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460, maxHeight: 780),
            child: Container(
              margin: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                  width: 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _pageController,
                    itemCount: widget.stories.length,
                    onPageChanged: (idx) {
                      setState(() => _currentIndex = idx);
                      widget.onStoryViewed(widget.stories[idx].id);
                    },
                    itemBuilder: (context, index) {
                      final story = widget.stories[index];
                      final product = story.featuredProduct;

                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              story.ringGradient.first.withValues(alpha: 0.35),
                              const Color(0xFF0F172A),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 64, 20, 24),
                        child: Column(
                          children: [
                            // Header row
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: story.ringGradient,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    story.icon,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        story.title,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                      Text(
                                        story.banglaSubtitle,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.75),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    story.badgeText,
                                    style: const TextStyle(
                                      color: Colors.amberAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            // Center showcase card
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.16),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (product?.primaryImageUrl != null &&
                                      product!.primaryImageUrl!.isNotEmpty)
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: SizedBox(
                                        height: 190,
                                        width: double.infinity,
                                        child: AppImage(
                                          product.primaryImageUrl!,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    )
                                  else
                                    Container(
                                      height: 150,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: story.ringGradient,
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Icon(
                                        story.icon,
                                        color: Colors.white,
                                        size: 64,
                                      ),
                                    ),
                                  const SizedBox(height: 14),
                                  Text(
                                    story.promoSubtitle ??
                                        product?.name ??
                                        story.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 17,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    product != null
                                        ? '৳${product.finalPrice.toStringAsFixed(0)}'
                                        : 'Verified Store Exclusive Highlight',
                                    style: const TextStyle(
                                      color: Color(0xFF34D399),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                  if (story.promoCode != null) ...[
                                    const SizedBox(height: 10),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () {
                                        Clipboard.setData(
                                          ClipboardData(text: story.promoCode!),
                                        );
                                        ref
                                            .read(claimedScratchCouponsProvider.notifier)
                                            .addCoupon(story.promoCode!);
                                        SoundService.playScratchReveal(ref);
                                        ChawaConfetti.burst(context);
                                        ChawaSnackbar.show(
                                          context,
                                          message:
                                              'Voucher ${story.promoCode} unlocked & saved to Checkout!',
                                          type: SnackbarType.success,
                                        );
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.amber
                                              .withValues(alpha: 0.2),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: Colors.amberAccent,
                                          ),
                                        ),
                                        child: Text(
                                          'TAP TO COPY VOUCHER: ${story.promoCode}',
                                          style: const TextStyle(
                                            color: Colors.amberAccent,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const Spacer(),
                            // Navigation & Action Row
                            Row(
                              children: [
                                IconButton.filledTonal(
                                  onPressed:
                                      _currentIndex > 0 ? _prevStory : null,
                                  icon: const Icon(
                                      Icons.arrow_back_ios_new_rounded,
                                      size: 18),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      if (product != null) {
                                        context.push(
                                          RoutePaths.productDetails(
                                            product.id,
                                          ),
                                        );
                                      } else {
                                        context.push(
                                            RoutePaths.customerProductList);
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.shopping_bag_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      product != null
                                          ? 'View Featured Product'
                                          : 'Explore Deals',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                IconButton.filledTonal(
                                  onPressed: _nextStory,
                                  icon: const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 18),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  // Top Story Progress Indicators
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Row(
                      children: List.generate(widget.stories.length, (i) {
                        final isDoneOrActive = i <= _currentIndex;
                        return Expanded(
                          child: Container(
                            height: 3.5,
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            decoration: BoxDecoration(
                              color: isDoneOrActive
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
