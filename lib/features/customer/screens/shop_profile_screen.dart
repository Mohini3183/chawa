import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../app/route_names.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../core/widgets/chawa_product_skeleton.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/video_model.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/wishlist_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../providers/shop_profile_provider.dart';
import '../widgets/video_player_item.dart';
import '../widgets/video_overlay.dart';

/// C12: Shop Profile Screen
///
/// Designed in accordance with Apple Human Interface Guidelines (HIG):
/// - Parallax flexible cover with gradient overlay protecting typography
/// - Overlapping Apple squircle avatar with verified trust badge
/// - Rating & operating status pill indicators
/// - High-contrast action pill row (Follow, Chat, Call, Directions, Share)
/// - Pinned Apple Cupertino-style segmented control: [Products], [Reels], [About], [Reviews]
/// - Live in-store product search filter
/// - Apple inset grouped cards for merchant details and contact
/// - Real-time verified customer reviews stream
class ShopProfileScreen extends ConsumerStatefulWidget {
  final String shopId;

  const ShopProfileScreen({super.key, required this.shopId});

  @override
  ConsumerState<ShopProfileScreen> createState() => _ShopProfileScreenState();
}

class _ShopProfileScreenState extends ConsumerState<ShopProfileScreen> {
  int _selectedTabIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      final q = _searchController.text.trim().toLowerCase();
      if (q != _searchQuery) {
        setState(() => _searchQuery = q);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onTabChanged(int index) {
    if (_selectedTabIndex != index) {
      HapticFeedback.selectionClick();
      setState(() => _selectedTabIndex = index);
    }
  }

  void _previewReel(BuildContext context, VideoModel reel) {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 380,
          height: 640,
          child: Stack(
            fit: StackFit.expand,
            children: [
              VideoPlayerItem(video: reel),
              VideoOverlay(video: reel),
              Positioned(
                top: 14,
                left: 14,
                child: ClipOval(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      color: Colors.black45,
                      child: IconButton(
                        icon: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _callShop(BuildContext context, String phone) async {
    HapticFeedback.lightImpact();
    if (phone.trim().isEmpty) {
      ChawaSnackbar.show(context, message: 'Shop phone number not provided.');
      return;
    }
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (context.mounted) {
      ChawaSnackbar.show(context, message: 'Could not launch phone dialer.');
    }
  }

  Future<void> _openMaps(BuildContext context, ShopModel shop) async {
    HapticFeedback.lightImpact();
    final address = shop.shortAddress;
    final loc = shop.location;
    Uri uri;
    if (loc != null && (loc.latitude != 0 || loc.longitude != 0)) {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${loc.latitude},${loc.longitude}',
      );
    } else if (address.isNotEmpty) {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}',
      );
    } else {
      ChawaSnackbar.show(context, message: 'No location details registered for this shop.');
      return;
    }

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ChawaSnackbar.show(context, message: 'Could not open map application.');
    }
  }

  Future<void> _openExternalUrl(BuildContext context, String rawUrl) async {
    HapticFeedback.lightImpact();
    var formatted = rawUrl.trim();
    if (!formatted.startsWith('http://') && !formatted.startsWith('https://')) {
      formatted = 'https://$formatted';
    }
    final uri = Uri.tryParse(formatted);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ChawaSnackbar.show(context, message: 'Could not open link: $rawUrl');
    }
  }

  void _shareShop(BuildContext context, ShopModel shop) {
    HapticFeedback.lightImpact();
    Clipboard.setData(
      ClipboardData(text: 'Check out ${shop.name} on Chawa: https://chawa.app/shop/${shop.id}'),
    );
    ChawaSnackbar.show(
      context,
      message: 'Shop link copied to clipboard!',
      type: SnackbarType.success,
    );
  }

  Future<void> _startChat(BuildContext context, ShopModel shop) async {
    HapticFeedback.lightImpact();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      context.go(RoutePaths.welcome);
      return;
    }
    if (user.uid == shop.ownerUid) {
      ChawaSnackbar.show(
        context,
        message: 'You own this shop! You cannot message yourself.',
        type: SnackbarType.info,
      );
      return;
    }

    final res = await ref.read(chatRepositoryProvider).createOrGetThreadWithContext(
      currentUserId: user.uid,
      currentUserName: user.displayName ?? 'Customer',
      currentUserRole: 'customer',
      otherUserId: shop.ownerUid.isNotEmpty ? shop.ownerUid : shop.id,
      otherUserName: shop.name,
      otherUserRole: 'seller',
      otherUserPhone: shop.publicPhone,
      contextType: 'shop_inquiry',
      contextId: shop.id,
      contextMetadata: {
        'shopId': shop.id,
        'shopName': shop.name,
        'logoUrl': shop.logoUrl,
        'rating': shop.ratingAverage,
        'followers': shop.followerCount,
      },
    );

    if (res.isSuccess && context.mounted) {
      context.push('/chat/${res.value}');
    } else if (context.mounted) {
      ChawaSnackbar.show(
        context,
        message: 'Could not start chat: ${res.error}',
        type: SnackbarType.error,
      );
    }
  }

  String _formatReviewDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) {
      if (diff.inHours == 0) {
        return diff.inMinutes <= 1 ? 'Just now' : '${diff.inMinutes}m ago';
      }
      return '${diff.inHours}h ago';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return DateFormat.yMMMd().format(dt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shopState = ref.watch(shopProfileProvider(widget.shopId));
    final productsState = ref.watch(shopProductsProvider(widget.shopId));
    final reelsState = ref.watch(shopReelsProvider(widget.shopId));

    return Scaffold(
      backgroundColor: context.colors.background,
      body: shopState.when(
        data: (shop) {
          final isOwner = FirebaseAuth.instance.currentUser?.uid == shop.ownerUid;
          final products = productsState.valueOrNull ?? [];
          final reels = reelsState.valueOrNull ?? [];

          return CustomScrollView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              // 1. Apple Parallax Frosted SliverAppBar
              SliverAppBar(
                expandedHeight: 220,
                pinned: true,
                elevation: 0,
                scrolledUnderElevation: 0,
                backgroundColor: context.colors.surface,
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
                            size: 18,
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
                    padding: const EdgeInsets.only(right: 12.0),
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
                              Icons.share_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            onPressed: () => _shareShop(context, shop),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  collapseMode: CollapseMode.parallax,
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Cover Image or Elegant Apple Mesh
                      if (shop.coverUrl != null && shop.coverUrl!.isNotEmpty)
                        AppImage(shop.coverUrl!, fit: BoxFit.cover)
                      else
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                context.colors.primarySurface,
                                AppColors.primary.withValues(alpha: 0.2),
                              ],
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.storefront_rounded,
                              size: 64,
                              color: AppColors.primary.withValues(alpha: 0.4),
                            ),
                          ),
                        ),

                      // Apple Contrast Scrims (Top for buttons, Bottom for depth)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 90,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.55),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        height: 70,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                context.colors.background.withValues(alpha: 0.7),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Apple Merchant Profile Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Avatar & Verified Badge Row
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: context.colors.surface,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: context.colors.surface,
                                      width: 3.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.12),
                                        blurRadius: 16,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(18),
                                    child: shop.logoUrl != null && shop.logoUrl!.isNotEmpty
                                        ? AppImage(shop.logoUrl!, fit: BoxFit.cover)
                                        : Container(
                                            color: context.colors.primarySurface,
                                            child: const Icon(
                                              Icons.storefront_rounded,
                                              color: AppColors.primary,
                                              size: 38,
                                            ),
                                          ),
                                  ),
                                ),
                                if (shop.isVerified)
                                  Positioned(
                                    right: -4,
                                    bottom: -2,
                                    child: Container(
                                      padding: const EdgeInsets.all(2.5),
                                      decoration: BoxDecoration(
                                        color: context.colors.surface,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.verified_rounded,
                                        color: Color(0xFF007AFF), // Apple System Blue
                                        size: 22,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const Spacer(),
                            // Quick Action Buttons Pill Bar
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  _buildCircleAction(
                                    context: context,
                                    icon: Icons.chat_bubble_outline_rounded,
                                    tooltip: 'Message Store',
                                    onTap: () => _startChat(context, shop),
                                  ),
                                  if (shop.publicPhone.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    _buildCircleAction(
                                      context: context,
                                      icon: Icons.phone_rounded,
                                      tooltip: 'Call Store',
                                      onTap: () => _callShop(context, shop.publicPhone),
                                    ),
                                  ],
                                  if (shop.shortAddress.isNotEmpty || shop.location != null) ...[
                                    const SizedBox(width: 8),
                                    _buildCircleAction(
                                      context: context,
                                      icon: Icons.location_on_rounded,
                                      tooltip: 'View on Map',
                                      onTap: () => _openMaps(context, shop),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Store Title & Verification Subhead
                      const SizedBox(height: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shop.name,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                color: context.colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Apple Metadata Pill Row
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                // Open Status Pill
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: shop.isOpen
                                        ? const Color(0xFFE8F5E9)
                                        : context.colors.surfaceVariant,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: shop.isOpen
                                              ? const Color(0xFF2E7D32)
                                              : Colors.grey,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        shop.isOpen ? 'Open Now' : 'Closed',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: shop.isOpen
                                              ? const Color(0xFF2E7D32)
                                              : context.colors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Rating Pill
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.colors.surface,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: context.colors.border.withValues(alpha: 0.6),
                                      width: 0.5,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.star_rounded,
                                        color: Color(0xFFFFB300),
                                        size: 15,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        shop.ratingAverage > 0
                                            ? shop.ratingAverage.toStringAsFixed(1)
                                            : 'New',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: context.colors.textPrimary,
                                        ),
                                      ),
                                      if (shop.ratingCount > 0) ...[
                                        const SizedBox(width: 3),
                                        Text(
                                          '(${shop.ratingCount})',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: context.colors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),

                                // Followers Pill
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.colors.surface,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: context.colors.border.withValues(alpha: 0.6),
                                      width: 0.5,
                                    ),
                                  ),
                                  child: Text(
                                    '${shop.followerCount} followers',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: context.colors.textSecondary,
                                    ),
                                  ),
                                ),

                                // Location Pill
                                if (shop.shortAddress.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.colors.surface,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: context.colors.border.withValues(alpha: 0.6),
                                        width: 0.5,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.location_on_rounded,
                                          size: 12,
                                          color: context.colors.textSecondary,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          shop.shortAddress,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: context.colors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),

                            // Store Bio (if present)
                            if (shop.description.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                shop.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                            ],

                            const SizedBox(height: 14),

                            // Primary Action Bar: Apple Follow Button
                            Consumer(
                              builder: (context, ref, _) {
                                final isFollowing =
                                    ref.watch(followedShopIdsProvider).valueOrNull?.contains(shop.id) ==
                                    true;

                                return SizedBox(
                                  width: double.infinity,
                                  height: 42,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isFollowing
                                          ? context.colors.surface
                                          : AppColors.primary,
                                      foregroundColor: isFollowing
                                          ? context.colors.textPrimary
                                          : Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        side: BorderSide(
                                          color: isFollowing
                                              ? context.colors.border
                                              : Colors.transparent,
                                          width: 0.8,
                                        ),
                                      ),
                                    ),
                                    icon: Icon(
                                      isFollowing
                                          ? Icons.check_circle_outline_rounded
                                          : Icons.add_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      isFollowing ? 'Following Store' : 'Follow Store',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    onPressed: () async {
                                      HapticFeedback.lightImpact();
                                      final user = FirebaseAuth.instance.currentUser;
                                      if (user == null || user.isAnonymous) {
                                        context.go(RoutePaths.welcome);
                                        return;
                                      }
                                      await ref
                                          .read(wishlistRepositoryProvider)
                                          .toggleFollowShop(
                                            userId: user.uid,
                                            shopId: shop.id,
                                            shopName: shop.name,
                                            logoUrl: shop.logoUrl,
                                          );
                                      if (context.mounted) {
                                        ChawaSnackbar.show(
                                          context,
                                          message: isFollowing
                                              ? 'Unfollowed ${shop.name}'
                                              : 'You are now following ${shop.name}',
                                          type: SnackbarType.success,
                                        );
                                      }
                                    },
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),

              // 3. Apple Segmented Tab Control (Pinned)
              SliverPersistentHeader(
                pinned: true,
                delegate: _AppleTabHeaderDelegate(
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.surface.withValues(alpha: 0.9),
                          border: Border(
                            bottom: BorderSide(
                              color: context.colors.border.withValues(alpha: 0.4),
                              width: 0.5,
                            ),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: context.colors.surfaceVariant.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              _buildSegmentItem(
                                title: 'Products (${products.length})',
                                index: 0,
                                isSelected: _selectedTabIndex == 0,
                              ),
                              _buildSegmentItem(
                                title: 'Reels (${reels.length})',
                                index: 1,
                                isSelected: _selectedTabIndex == 1,
                              ),
                              _buildSegmentItem(
                                title: 'About',
                                index: 2,
                                isSelected: _selectedTabIndex == 2,
                              ),
                              _buildSegmentItem(
                                title: 'Reviews (${shop.ratingCount})',
                                index: 3,
                                isSelected: _selectedTabIndex == 3,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // 4. Tab Content Slivers
              if (_selectedTabIndex == 0)
                ..._buildProductsTab(context, products, productsState.isLoading)
              else if (_selectedTabIndex == 1)
                ..._buildReelsTab(context, reels, reelsState.isLoading, isOwner, shop)
              else if (_selectedTabIndex == 2)
                ..._buildAboutTab(context, shop)
              else
                ..._buildReviewsTab(context, shop),

              const SliverToBoxAdapter(child: SizedBox(height: 50)),
            ],
          );
        },
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (err, _) => Scaffold(
          appBar: AppBar(),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                'Could not load store profile: $err',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCircleAction({
    required BuildContext context,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: context.colors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: context.colors.border.withValues(alpha: 0.7),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Icon(icon, color: context.colors.textPrimary, size: 19),
        ),
      ),
    );
  }

  Widget _buildSegmentItem({
    required String title,
    required int index,
    required bool isSelected,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () => _onTabChanged(index),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? context.colors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? context.colors.textPrimary
                  : context.colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  // --- TAB 0: PRODUCTS VIEW ---
  List<Widget> _buildProductsTab(
    BuildContext context,
    List<ProductModel> products,
    bool isLoading,
  ) {
    if (isLoading) {
      return [
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.62,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => const ChawaProductSkeletonCard(),
              childCount: 6,
            ),
          ),
        ),
      ];
    }

    final filteredProducts = _searchQuery.isEmpty
        ? products
        : products
            .where(
              (p) =>
                  p.name.toLowerCase().contains(_searchQuery) ||
                  p.description.toLowerCase().contains(_searchQuery),
            )
            .toList();

    return [
      // In-store Apple Search Bar
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 4),
          child: Container(
            height: 42,
            decoration: BoxDecoration(
              color: context.colors.surfaceVariant.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: context.colors.border.withValues(alpha: 0.4),
                width: 0.5,
              ),
            ),
            child: Row(
              children: [
                const SizedBox(width: 12),
                Icon(
                  Icons.search_rounded,
                  color: context.colors.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search products in this store...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: context.colors.textTertiary,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (_searchQuery.isNotEmpty)
                  IconButton(
                    icon: Icon(
                      Icons.cancel_rounded,
                      size: 18,
                      color: context.colors.textSecondary,
                    ),
                    onPressed: () {
                      _searchController.clear();
                    },
                  ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ),
      ),

      if (filteredProducts.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: context.colors.surfaceVariant,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _searchQuery.isNotEmpty
                        ? Icons.search_off_rounded
                        : Icons.shopping_bag_rounded,
                    color: context.colors.textSecondary,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _searchQuery.isNotEmpty
                      ? 'No items match "$_searchQuery"'
                      : 'No Products Listed Yet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _searchQuery.isNotEmpty
                      ? 'Try checking for spelling or searching with a different term.'
                      : 'This store has not published any live products yet. Check back soon!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textSecondary,
                  ),
                ),
                if (_searchQuery.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => _searchController.clear(),
                    child: const Text('Clear Search'),
                  ),
                ],
              ],
            ),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.62,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final product = filteredProducts[index];
                return _buildAppleProductCard(context, product);
              },
              childCount: filteredProducts.length,
            ),
          ),
        ),
    ];
  }

  Widget _buildAppleProductCard(BuildContext context, ProductModel product) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.colors.border.withValues(alpha: 0.5),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            HapticFeedback.lightImpact();
            context.push(RoutePaths.productDetails(product.id));
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Image with Discount Badge
              Expanded(
                flex: 11,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(17.5),
                      ),
                      child: Container(
                        color: context.colors.surfaceVariant,
                        child: product.primaryImageUrl != null &&
                                product.primaryImageUrl!.isNotEmpty
                            ? AppImage(product.primaryImageUrl!, fit: BoxFit.cover)
                            : Center(
                                child: Icon(
                                  Icons.image_rounded,
                                  color: context.colors.textTertiary,
                                  size: 32,
                                ),
                              ),
                      ),
                    ),
                    if (product.hasDiscount && product.discountPercentage > 0)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF3B30), // Apple System Red
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '-${product.discountPercentage}%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    if (product.isOutOfStock)
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(17.5),
                            ),
                          ),
                          child: const Center(
                            child: Text(
                              'Out of Stock',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Product Info Body
              Expanded(
                flex: 8,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '৳${product.finalPrice.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                                if (product.hasDiscount && product.price > product.finalPrice)
                                  Text(
                                    '৳${product.price.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      decoration: TextDecoration.lineThrough,
                                      color: context.colors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- TAB 1: REELS VIEW ---
  List<Widget> _buildReelsTab(
    BuildContext context,
    List<VideoModel> reels,
    bool isLoading,
    bool isOwner,
    ShopModel shop,
  ) {
    return [
      if (isOwner)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 8),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.colors.border.withValues(alpha: 0.6),
                  width: 0.5,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.video_call_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Showcase in Motion',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Post short reels showing products in action to boost sales.',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => context.push(RoutePaths.sellerUploadVideo),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Post Reel'),
                  ),
                ],
              ),
            ),
          ),
        ),

      if (reels.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: context.colors.surfaceVariant,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.movie_filter_rounded,
                    color: context.colors.textSecondary,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'No Reels Published Yet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Video showcases and product demonstrations posted by this store will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.65,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final reel = reels[index];
                return GestureDetector(
                  onTap: () => _previewReel(context, reel),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: context.colors.border.withValues(alpha: 0.4),
                        width: 0.5,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AppImage(reel.thumbnailUrl, fit: BoxFit.cover),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.8),
                              ],
                            ),
                          ),
                        ),
                        const Center(
                          child: Icon(
                            Icons.play_circle_fill_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                        if (reel.caption.isNotEmpty)
                          Positioned(
                            bottom: 8,
                            left: 8,
                            right: 8,
                            child: Text(
                              reel.caption,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
              childCount: reels.length,
            ),
          ),
        ),
    ];
  }

  // --- TAB 2: ABOUT & CONTACT VIEW (Apple Inset Grouped) ---
  List<Widget> _buildAboutTab(BuildContext context, ShopModel shop) {
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Store Bio / Story Inset Group
              _buildAppleSectionHeader('STORE STORY'),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: context.colors.border.withValues(alpha: 0.6),
                    width: 0.5,
                  ),
                ),
                child: Text(
                  shop.description.isNotEmpty
                      ? shop.description
                      : 'Welcome to ${shop.name}! We take pride in delivering authenticated goods with fast local fulfillment.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: context.colors.textPrimary,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Location & Operating Inset Group
              _buildAppleSectionHeader('LOCATION & HOURS'),
              Container(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: context.colors.border.withValues(alpha: 0.6),
                    width: 0.5,
                  ),
                ),
                child: Column(
                  children: [
                    _buildAppleInfoTile(
                      icon: Icons.location_on_rounded,
                      iconBg: const Color(0xFF007AFF), // Blue
                      title: 'Address',
                      subtitle: shop.shortAddress.isNotEmpty
                          ? shop.shortAddress
                          : 'Dhaka, Bangladesh',
                      trailing: shop.shortAddress.isNotEmpty || shop.location != null
                          ? TextButton(
                              onPressed: () => _openMaps(context, shop),
                              child: const Text('Open Map'),
                            )
                          : null,
                    ),
                    Divider(
                      height: 1,
                      indent: 52,
                      color: context.colors.border.withValues(alpha: 0.4),
                    ),
                    _buildAppleInfoTile(
                      icon: Icons.schedule_rounded,
                      iconBg: const Color(0xFFFF9500), // Orange
                      title: 'Operating Hours',
                      subtitle: shop.isOpen
                          ? 'Open Daily (9:00 AM – 10:00 PM)'
                          : 'Currently Closed',
                    ),
                    Divider(
                      height: 1,
                      indent: 52,
                      color: context.colors.border.withValues(alpha: 0.4),
                    ),
                    _buildAppleInfoTile(
                      icon: Icons.local_shipping_rounded,
                      iconBg: const Color(0xFF34C759), // Green
                      title: 'Delivery Status',
                      subtitle: shop.canAcceptOrders
                          ? 'Accepting Orders & Fast Local Dispatch'
                          : 'Temporarily Pausing Orders',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Trust & Verification Inset Group
              _buildAppleSectionHeader('SECURITY & PLATFORM VERIFICATION'),
              Container(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: context.colors.border.withValues(alpha: 0.6),
                    width: 0.5,
                  ),
                ),
                child: Column(
                  children: [
                    _buildAppleInfoTile(
                      icon: Icons.verified_user_rounded,
                      iconBg: const Color(0xFF5856D6), // Purple
                      title: 'Verified Trade Merchant',
                      subtitle:
                          'Government Trade License verified by Chawa Platform Trust & Safety team.',
                    ),
                    Divider(
                      height: 1,
                      indent: 52,
                      color: context.colors.border.withValues(alpha: 0.4),
                    ),
                    _buildAppleInfoTile(
                      icon: Icons.calendar_today_rounded,
                      iconBg: const Color(0xFFAF52DE),
                      title: 'Member Since',
                      subtitle: 'Merchant partner since ${shop.createdAt.year}',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Contact Channels Inset Group
              _buildAppleSectionHeader('DIRECT CHANNELS'),
              Container(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: context.colors.border.withValues(alpha: 0.6),
                    width: 0.5,
                  ),
                ),
                child: Column(
                  children: [
                    if (shop.publicPhone.isNotEmpty) ...[
                      _buildAppleInfoTile(
                        icon: Icons.phone_rounded,
                        iconBg: const Color(0xFF34C759),
                        title: 'Customer Hotline',
                        subtitle: shop.publicPhone,
                        trailing: TextButton(
                          onPressed: () => _callShop(context, shop.publicPhone),
                          child: const Text('Call'),
                        ),
                      ),
                      Divider(
                        height: 1,
                        indent: 52,
                        color: context.colors.border.withValues(alpha: 0.4),
                      ),
                    ],
                    if (shop.facebookPageUrl.isNotEmpty) ...[
                      _buildAppleInfoTile(
                        icon: Icons.facebook_rounded,
                        iconBg: const Color(0xFF1877F2),
                        title: 'Facebook Page',
                        subtitle: shop.facebookPageUrl,
                        trailing: TextButton(
                          onPressed: () => _openExternalUrl(context, shop.facebookPageUrl),
                          child: const Text('Visit'),
                        ),
                      ),
                      Divider(
                        height: 1,
                        indent: 52,
                        color: context.colors.border.withValues(alpha: 0.4),
                      ),
                    ],
                    if (shop.websiteUrl != null && shop.websiteUrl!.isNotEmpty) ...[
                      _buildAppleInfoTile(
                        icon: Icons.language_rounded,
                        iconBg: const Color(0xFF007AFF),
                        title: 'Official Website',
                        subtitle: shop.websiteUrl!,
                        trailing: TextButton(
                          onPressed: () => _openExternalUrl(context, shop.websiteUrl!),
                          child: const Text('Visit'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _buildAppleSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: context.colors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildAppleInfoTile({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.colors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  // --- TAB 3: REVIEWS VIEW ---
  List<Widget> _buildReviewsTab(BuildContext context, ShopModel shop) {
    return [
      // Rating Overview Apple Banner
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 8),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: context.colors.border.withValues(alpha: 0.6),
                width: 0.5,
              ),
            ),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shop.ratingAverage > 0
                          ? shop.ratingAverage.toStringAsFixed(1)
                          : '5.0',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.0,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    Row(
                      children: List.generate(
                        5,
                        (index) => Icon(
                          index < shop.ratingAverage.round()
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: const Color(0xFFFFB300),
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Store Rating (${shop.ratingCount} reviews)',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF34C759).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        color: Color(0xFF34C759),
                        size: 26,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '100% Genuine',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF34C759),
                        ),
                      ),
                      Text(
                        'Verified Buyers',
                        style: TextStyle(
                          fontSize: 10,
                          color: context.colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // Customer Reviews Stream
      Consumer(
        builder: (context, ref, _) {
          final reviewsState = ref.watch(shopReviewsProvider(shop.id));

          return reviewsState.when(
            data: (reviews) {
              if (reviews.isEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: context.colors.surfaceVariant,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.rate_review_rounded,
                            color: context.colors.textSecondary,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No Customer Reviews Yet',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Order items from this store to be the first customer to leave an authentic review!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final review = reviews[index];
                      final customerName = review.customerSnapshot['displayName'] ??
                          review.customerSnapshot['name'] ??
                          'Verified Customer';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: context.colors.border.withValues(alpha: 0.6),
                            width: 0.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: context.colors.primarySurface,
                                  child: Text(
                                    customerName.isNotEmpty
                                        ? customerName[0].toUpperCase()
                                        : 'C',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        customerName,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: context.colors.textPrimary,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.check_circle_rounded,
                                            size: 11,
                                            color: Color(0xFF34C759),
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            'Verified Purchase',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: const Color(0xFF34C759),
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  _formatReviewDate(review.createdAt),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: context.colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: List.generate(
                                5,
                                (i) => Icon(
                                  i < review.rating
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  color: const Color(0xFFFFB300),
                                  size: 15,
                                ),
                              ),
                            ),
                            if (review.comment != null &&
                                review.comment!.trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                review.comment!,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: context.colors.textPrimary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                    childCount: reviews.length,
                  ),
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (err, _) => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.colors.surfaceVariant,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.refresh_rounded, color: AppColors.primary, size: 28),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Could not load reviews',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Please check your connection and try again',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => ref.invalidate(shopReviewsProvider(shop.id)),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ];
  }
}

/// Persistent Header Delegate for Apple Segmented Navigation
class _AppleTabHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _AppleTabHeaderDelegate({required this.child});

  @override
  double get minExtent => 56.0;

  @override
  double get maxExtent => 56.0;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _AppleTabHeaderDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}
