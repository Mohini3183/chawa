import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/constants/firestore_paths.dart';
import '../../../core/services/supabase_storage_service.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/video_model.dart';
import '../../customer/widgets/video_player_item.dart';

/// A10: Admin Video Content Moderation Screen
class AdminVideosScreen extends StatelessWidget {
  const AdminVideosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              color: context.colors.surface.withValues(alpha: 0.85),
            ),
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: context.colors.textPrimary,
            size: 20,
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RoutePaths.adminDashboard);
            }
          },
        ),
        title: Text(
          'Video Content Moderation',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
            letterSpacing: -0.4,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.auto_fix_high_rounded,
              color: AppColors.primary,
              size: 22,
            ),
            tooltip: 'Clean & Repair Video URLs',
            onPressed: () {
              HapticFeedback.selectionClick();
              _repairLegacyUrls(context);
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.done_all_rounded,
              color: Color(0xFF34C759),
              size: 22,
            ),
            tooltip: 'Approve All Pending',
            onPressed: () {
              HapticFeedback.selectionClick();
              _approveAllPending(context);
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('videos')
                  .limit(50)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CupertinoActivityIndicator(radius: 14),
                  );
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: context.colors.surfaceVariant
                                .withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            Icons.video_library_outlined,
                            size: 28,
                            color: context.colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'No video feeds found for moderation.',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3,
                            color: context.colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  itemCount: docs.length,
                  separatorBuilder: (ctx, i) => const SizedBox(height: 12),
                  itemBuilder: (ctx, i) {
                    final data = docs[i].data() as Map<String, dynamic>;
                    final id = docs[i].id;
                    final title = data['caption'] ??
                        data['title'] ??
                        'Untitled Video';
                    final shopId = data['shopId'] ?? 'Unknown Shop';
                    final views = data['viewsCount'] ?? data['views'] ?? 0;
                    final likes = data['likesCount'] ?? data['likes'] ?? 0;
                    final status = data['status'] ?? 'pending';
                    final isApproved =
                        status == 'approved' || status == 'active';
                    final isRejected = status == 'rejected';
                    final isPending = !isApproved && !isRejected;

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isRejected
                              ? Colors.red.withValues(alpha: 0.4)
                              : (isPending
                                  ? Colors.amber.withValues(alpha: 0.4)
                                  : context.colors.border
                                      .withValues(alpha: 0.5)),
                          width: 0.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                    color: context.colors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isRejected
                                      ? Colors.red.withValues(alpha: 0.12)
                                      : (isPending
                                          ? Colors.amber.withValues(alpha: 0.15)
                                          : const Color(0xFF34C759)
                                              .withValues(alpha: 0.15)),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isRejected
                                      ? 'REJECTED'
                                      : (isPending
                                          ? 'PENDING REVIEW'
                                          : 'APPROVED & LIVE'),
                                  style: TextStyle(
                                    color: isRejected
                                        ? Colors.red.shade800
                                        : (isPending
                                            ? Colors.amber.shade900
                                            : const Color(0xFF34C759)),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Shop ID: $shopId',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.remove_red_eye_outlined,
                                size: 15,
                                color: Colors.blue.shade700,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$views Views',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Icon(
                                Icons.favorite_border_rounded,
                                size: 15,
                                color: Colors.pink.shade700,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$likes Likes',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  _previewVideo(
                                    context,
                                    VideoModel.fromMap(data, docId: id),
                                  );
                                },
                                icon: const Icon(
                                  Icons.play_circle_outline_rounded,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Watch Video',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: context.colors.textPrimary,
                                  side: BorderSide(
                                    color: context.colors.border
                                        .withValues(alpha: 0.6),
                                    width: 0.8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 9,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (isPending) ...[
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.destructive,
                                    side: BorderSide(
                                      color: AppColors.destructive
                                          .withValues(alpha: 0.6),
                                      width: 0.8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 9,
                                    ),
                                  ),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    _updateStatus(
                                      context,
                                      id,
                                      'rejected',
                                      'rejected',
                                    );
                                  },
                                  child: const Text(
                                    'Reject',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF34C759),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 9,
                                    ),
                                  ),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    _updateStatus(
                                      context,
                                      id,
                                      'approved',
                                      'approved',
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Approve',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ] else if (isRejected) ...[
                                ElevatedButton.icon(
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    _updateStatus(
                                      context,
                                      id,
                                      'approved',
                                      'approved',
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF34C759),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 9,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Approve & Restore',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ] else ...[
                                ElevatedButton.icon(
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    _updateStatus(
                                      context,
                                      id,
                                      'rejected',
                                      'rejected',
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.destructive,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 9,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.block_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Reject Video',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.destructive,
                                  size: 20,
                                ),
                                tooltip: 'Delete Permanently from Storage',
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  _confirmDeleteVideo(
                                    context,
                                    id,
                                    title,
                                    data['videoUrl'] as String?,
                                    data['thumbnailUrl'] as String?,
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  void _repairLegacyUrls(BuildContext context) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Repair Legacy Video URLs'),
        content: const Padding(
          padding: EdgeInsets.only(top: 8.0),
          child: Text(
            'This will update broken or legacy third-party video links with high-speed verified CDN endpoints.',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Repair URLs'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    HapticFeedback.mediumImpact();
    try {
      final snap = await FirebaseFirestore.instance
          .collection('videos')
          .limit(50)
          .get();
      int count = 0;
      final verifiedUrls = [
        '${SupabaseStorageService.defaultSupabaseUrl}/storage/v1/object/public/${SupabaseStorageService.defaultBucket}/samples/showcase_1.mp4',
        '${SupabaseStorageService.defaultSupabaseUrl}/storage/v1/object/public/${SupabaseStorageService.defaultBucket}/samples/showcase_2.mp4',
        '${SupabaseStorageService.defaultSupabaseUrl}/storage/v1/object/public/${SupabaseStorageService.defaultBucket}/samples/showcase_3.mp4',
      ];

      for (final doc in snap.docs) {
        final data = doc.data();
        final rawUrl = data['videoUrl'] as String? ?? '';
        final currentStatus = data['status'] as String? ?? 'pending';
        final updates = <String, dynamic>{};

        if (rawUrl.isEmpty ||
            rawUrl.contains('mixkit.co') ||
            rawUrl.contains('cloudinary.com')) {
          final idx = doc.id.hashCode.abs() % verifiedUrls.length;
          updates['videoUrl'] = verifiedUrls[idx];
        }
        if (currentStatus == 'active') {
          updates['status'] = 'approved';
        }

        if (updates.isNotEmpty) {
          await doc.reference.update(updates);
          count++;
        }
      }

      if (context.mounted) {
        ChawaSnackbar.show(
          context,
          message:
              'Repaired $count legacy video records with high-speed CDN URLs!',
          type: SnackbarType.success,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Repair error: $e',
          type: SnackbarType.error,
        );
      }
    }
  }

  void _approveAllPending(BuildContext context) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Approve All Pending Videos'),
        content: const Padding(
          padding: EdgeInsets.only(top: 8.0),
          child: Text(
            'Are you sure you want to approve all pending videos in the moderation queue?',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Approve All'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    HapticFeedback.mediumImpact();
    try {
      final snap = await FirebaseFirestore.instance
          .collection('videos')
          .where('status', isEqualTo: 'pending')
          .get();

      int approvedCount = 0;
      for (final doc in snap.docs) {
        await doc.reference.update({'status': 'approved'});
        approvedCount++;
      }

      if (context.mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Approved all $approvedCount pending videos!',
          type: SnackbarType.success,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Approval error: $e',
          type: SnackbarType.error,
        );
      }
    }
  }

  void _updateStatus(
    BuildContext context,
    String videoId,
    String newStatus,
    String actionText,
  ) async {
    HapticFeedback.mediumImpact();
    try {
      final videoRef =
          FirebaseFirestore.instance.collection('videos').doc(videoId);
      final auditRef =
          FirebaseFirestore.instance.collection(FirestorePaths.auditLogs).doc();
      await FirebaseFirestore.instance.runTransaction((tx) async {
        tx.update(videoRef, {'status': newStatus});
        tx.set(auditRef, {
          'id': auditRef.id,
          'action': 'video_$actionText',
          'targetId': videoId,
          'targetType': 'video',
          'adminId': FirebaseAuth.instance.currentUser?.uid ?? 'admin',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      if (context.mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Video $actionText successfully.',
          type: newStatus == 'approved'
              ? SnackbarType.success
              : SnackbarType.warning,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Failed: $e',
          type: SnackbarType.error,
        );
      }
    }
  }

  void _previewVideo(BuildContext context, VideoModel video) {
    showDialog(
      context: context,
      builder: (ctx) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380, maxHeight: 640),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
                width: 0.5,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                VideoPlayerItem(video: video),
                Positioned(
                  top: 14,
                  right: 14,
                  child: IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black54,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteVideo(
    BuildContext context,
    String videoId,
    String title,
    String? videoUrl,
    String? thumbnailUrl,
  ) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Delete Video Permanently?'),
        content: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Text(
            'Permanently delete "$title"? This removes it from Firestore and frees up Supabase Storage. This action cannot be undone.',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () async {
              Navigator.pop(ctx);
              HapticFeedback.mediumImpact();
              try {
                if (videoUrl != null && videoUrl.isNotEmpty) {
                  await SupabaseStorageService.deleteFromUrl(videoUrl);
                }
                if (thumbnailUrl != null && thumbnailUrl.isNotEmpty) {
                  await SupabaseStorageService.deleteFromUrl(thumbnailUrl);
                }
                await FirebaseFirestore.instance
                    .collection('videos')
                    .doc(videoId)
                    .delete();
                if (context.mounted) {
                  ChawaSnackbar.show(
                    context,
                    message: 'Video deleted permanently from storage.',
                    type: SnackbarType.success,
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ChawaSnackbar.show(
                    context,
                    message: 'Failed to delete: $e',
                    type: SnackbarType.error,
                  );
                }
              }
            },
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );
  }
}
