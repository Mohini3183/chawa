import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../data/models/video_model.dart';
import '../../../data/repositories/video_repository.dart';
import '../../../data/repositories/wishlist_repository.dart';
import '../../customer/providers/shop_profile_provider.dart';
import 'video_product_card.dart';

/// C31: Video Overlay
/// Floats on top of the VideoPlayerItem to show social actions and the product card.
/// Note: Per user policy (§C12), public comments are strictly disallowed on videos.
class VideoOverlay extends ConsumerWidget {
  final VideoModel video;

  const VideoOverlay({super.key, required this.video});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shopState = ref.watch(shopProfileProvider(video.shopId));
    final isLiked =
        ref.watch(likedVideoIdsProvider).valueOrNull?.contains(video.id) == true;
    final isSaved =
        ref.watch(savedVideoIdsProvider).valueOrNull?.contains(video.id) == true;
    final isFollowing =
        ref.watch(followedShopIdsProvider).valueOrNull?.contains(video.shopId) == true;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Left Side: Shop info and Caption
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 16, bottom: 8, right: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    shopState.when(
                      data: (shop) {
                        final handle = (shop.nameLower.isNotEmpty
                                ? shop.nameLower
                                : shop.name.toLowerCase())
                            .replaceAll(' ', '');
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: GestureDetector(
                                onTap: () => context.push(
                                  RoutePaths.shopProfile(shop.id),
                                ),
                                child: Text(
                                  '@$handle',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black87,
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => _requireAuth(context, () async {
                                final user = FirebaseAuth.instance.currentUser!;
                                await ref
                                    .read(wishlistRepositoryProvider)
                                    .toggleFollowShop(
                                      userId: user.uid,
                                      shopId: shop.id,
                                      shopName: shop.name,
                                      logoUrl: shop.logoUrl,
                                    );
                              }),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: isFollowing
                                      ? Colors.white24
                                      : AppColors.primary,
                                  borderRadius: BorderRadius.circular(12),
                                  border: isFollowing
                                      ? Border.all(
                                          color: Colors.white60,
                                          width: 0.8,
                                        )
                                      : null,
                                ),
                                child: Text(
                                  isFollowing ? 'Following' : '+ Follow',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                      loading: () => const Text(
                        '@shop',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      error: (err, stack) => const Text(
                        '@shop',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      video.caption,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),

            // Right Side: Social Actions
            Padding(
              padding: const EdgeInsets.only(right: 16, bottom: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Shop Avatar
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                      color: Colors.black54,
                    ),
                    child: shopState.when(
                      data: (shop) {
                        return GestureDetector(
                          onTap: () =>
                              context.push(RoutePaths.shopProfile(shop.id)),
                          child:
                              (shop.logoUrl != null && shop.logoUrl!.isNotEmpty)
                                  ? ClipOval(
                                      child: Image.network(
                                        shop.logoUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) =>
                                            const Icon(
                                          Icons.storefront_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.storefront_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                        );
                      },
                      loading: () => const Icon(
                        Icons.storefront_rounded,
                        color: Colors.white70,
                        size: 20,
                      ),
                      error: (err, stack) => const Icon(
                        Icons.storefront_rounded,
                        color: Colors.white70,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Like Action
                  _buildAction(
                    context,
                    icon: isLiked ? Icons.favorite : Icons.favorite_border,
                    label: '${video.likesCount + (isLiked ? 1 : 0)}',
                    color: isLiked ? AppColors.destructive : Colors.white,
                    onTap: () => _requireAuth(context, () async {
                      final user = FirebaseAuth.instance.currentUser!;
                      await ref
                          .read(videoRepositoryProvider)
                          .toggleLikeVideo(userId: user.uid, videoId: video.id);
                    }),
                  ),
                  const SizedBox(height: 14),

                  // Save / Bookmark Action
                  _buildAction(
                    context,
                    icon: isSaved ? Icons.bookmark : Icons.bookmark_border,
                    label: isSaved ? 'Saved' : 'Save',
                    color: isSaved ? AppColors.primary : Colors.white,
                    onTap: () => _requireAuth(context, () async {
                      final user = FirebaseAuth.instance.currentUser!;
                      await ref
                          .read(videoRepositoryProvider)
                          .toggleSaveVideo(
                            userId: user.uid,
                            videoId: video.id,
                            video: video,
                          );
                      if (context.mounted) {
                        ChawaSnackbar.show(context, message: isSaved
                                  ? 'Removed from saved videos'
                                  : 'Saved video!',);
                      }
                    }),
                  ),
                  const SizedBox(height: 14),

                  // Share Action
                  _buildAction(
                    context,
                    icon: Icons.share_outlined,
                    label: '${video.sharesCount}',
                    onTap: () async {
                      await Clipboard.setData(
                        ClipboardData(
                          text: 'https://chawa.app/video/${video.id}',
                        ),
                      );
                      await ref
                          .read(videoRepositoryProvider)
                          .incrementShareCount(video.id);
                      if (context.mounted) {
                        ChawaSnackbar.show(context, message: 'Video link copied to clipboard! 📋', type: SnackbarType.info);
                      }
                    },
                  ),
                  const SizedBox(height: 14),

                  // Report Action
                  _buildAction(
                    context,
                    icon: Icons.flag_outlined,
                    label: 'Report',
                    onTap: () => _requireAuth(context, () {
                      _showReportSheet(context, ref, video.id);
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),

        // Bottom: Direct Product Link
        VideoProductCard(productId: video.productId),

        // Safe area padding for bottom nav so product card floats safely above tab bar
        SizedBox(height: kBottomNavigationBarHeight + MediaQuery.of(context).padding.bottom + 12),
      ],
    ),
  ),
);
  }

  void _requireAuth(BuildContext context, VoidCallback onSuccess) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      context.go(RoutePaths.welcome);
    } else {
      onSuccess();
    }
  }

  void _showReportSheet(BuildContext context, WidgetRef ref, String videoId) {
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
              'Report Video',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ...[
              'Inappropriate content',
              'Spam / Misleading',
              'Scam / Fraud',
              'Other',
            ].map(
              (reason) => ListTile(
                title: Text(reason),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final user = FirebaseAuth.instance.currentUser;
                  if (user != null) {
                    await ref
                        .read(videoRepositoryProvider)
                        .reportVideo(
                          userId: user.uid,
                          videoId: videoId,
                          reason: reason,
                        );
                    if (context.mounted) {
                      ChawaSnackbar.show(context, message: 'Thank you. We have received your report.', type: SnackbarType.success);}
                  }
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildAction(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color color = Colors.white,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: color,
            size: 28,
            shadows: const [
              Shadow(color: Colors.black87, blurRadius: 4),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 11,
              shadows: [Shadow(color: Colors.black87, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }
}
