import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/promotion_model.dart';
import '../../../data/repositories/promotion_repository.dart';

/// C45: Admin Promotions, Scratch Card Rewards & Story Highlights Screen
/// Interface to manage platform-wide banners, coupon codes, scratch card rewards, and story highlights.
class AdminPromotionsScreen extends ConsumerStatefulWidget {
  const AdminPromotionsScreen({super.key});

  @override
  ConsumerState<AdminPromotionsScreen> createState() =>
      _AdminPromotionsScreenState();
}

class _AdminPromotionsScreenState extends ConsumerState<AdminPromotionsScreen> {
  void _showCreateDialog() {
    final titleController = TextEditingController();
    final subController = TextEditingController();
    final codeController = TextEditingController();
    final discountController = TextEditingController(text: '50');
    bool isScratchReward = true;
    bool isStoryHighlight = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 560),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: context.colors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'New Campaign, Scratch Reward & Story',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Configure platform-wide banners, post-order Scratch Card rewards, and Home Story Highlights.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: context.colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      CupertinoTextField(
                        controller: titleController,
                        placeholder: 'Campaign Title (e.g. Eid Mega Celebration)',
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        style: TextStyle(color: context.colors.textPrimary),
                        decoration: BoxDecoration(
                          color: context.colors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      CupertinoTextField(
                        controller: subController,
                        placeholder: 'Subtitle / Offer (e.g. Instant ৳50 Off on Verified Shops)',
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        style: TextStyle(color: context.colors.textPrimary),
                        decoration: BoxDecoration(
                          color: context.colors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: CupertinoTextField(
                              controller: codeController,
                              textCapitalization: TextCapitalization.characters,
                              placeholder: 'Coupon Code (e.g. CHAWA50)',
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              style: TextStyle(color: context.colors.textPrimary),
                              decoration: BoxDecoration(
                                color: context.colors.surfaceVariant,
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 130,
                            child: CupertinoTextField(
                              controller: discountController,
                              keyboardType: TextInputType.number,
                              placeholder: 'Discount (৳)',
                              prefix: const Padding(
                                padding: EdgeInsets.only(left: 10),
                                child: Text(
                                  '৳',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 12,
                              ),
                              style: TextStyle(color: context.colors.textPrimary),
                              decoration: BoxDecoration(
                                color: context.colors.surfaceVariant,
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeTrackColor: AppColors.primary,
                        title: Text(
                          'Include in Post-Order Scratch Cards',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          'Customers can win this coupon by scratching their order confirmation card',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: context.colors.textSecondary,
                          ),
                        ),
                        value: isScratchReward,
                        onChanged: (val) =>
                            setSheetState(() => isScratchReward = val),
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeTrackColor: AppColors.primary,
                        title: Text(
                          'Feature in Home Story Highlights',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          'Publish in the circular Story Highlights ring on Customer Home',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: context.colors.textSecondary,
                          ),
                        ),
                        value: isStoryHighlight,
                        onChanged: (val) =>
                            setSheetState(() => isStoryHighlight = val),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () async {
                            if (titleController.text.trim().isEmpty) return;
                            SoundService.playTap(ref);
                            final repo = ref.read(promotionRepositoryProvider);
                            final auth = FirebaseAuth.instance.currentUser;
                            final now = DateTime.now();
                            final code = codeController.text.trim().toUpperCase();
                            final discount =
                                double.tryParse(discountController.text.trim()) ??
                                    0.0;

                            final newPromo = PromotionModel(
                              id: '',
                              title: titleController.text.trim(),
                              subtitle: subController.text.trim().isEmpty
                                  ? (discount > 0
                                      ? 'Active • Save ৳${discount.toInt()}'
                                      : 'Active Campaign')
                                  : subController.text.trim(),
                              targetRole: 'customer',
                              status: PromotionStatus.active,
                              colors: const ['#059669', '#2563EB'],
                              createdAt: now,
                              updatedAt: now,
                              startDate: now.subtract(const Duration(minutes: 1)),
                              ownerId: auth?.uid ?? 'system',
                              ownerType: 'platform',
                              metadata: {
                                if (code.isNotEmpty) 'couponCode': code,
                                if (discount > 0) 'discountAmount': discount,
                                'discountType': 'fixed',
                                'isScratchReward': isScratchReward,
                                'isStoryHighlight': isStoryHighlight,
                              },
                            );

                            Navigator.pop(ctx);
                            await repo.createPromotion(newPromo);

                            if (mounted) {
                              ChawaSnackbar.show(
                                this.context,
                                message:
                                    'Promotion banner & Scratch/Story reward published!',
                                type: SnackbarType.success,
                              );
                            }
                          },
                          icon: const Icon(Icons.rocket_launch_rounded, size: 18),
                          label: const Text(
                            'Publish Campaign & Reward',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showOptionsSheet(PromotionModel banner) {
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(
          banner.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        message: Text(
          banner.couponCode != null
              ? '${banner.subtitle} • Code: ${banner.couponCode} (৳${banner.discountAmount.toInt()} OFF)'
              : banner.subtitle,
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () async {
              Navigator.pop(ctx);
              HapticFeedback.selectionClick();
              final repo = ref.read(promotionRepositoryProvider);
              final updatedMeta = Map<String, dynamic>.from(banner.metadata);
              updatedMeta['isScratchReward'] = !banner.isScratchReward;
              await repo.updatePromotion(banner.id, {
                'metadata': updatedMeta,
              });
              if (mounted) {
                ChawaSnackbar.show(
                  context,
                  message: banner.isScratchReward
                      ? 'Removed from Scratch Card Pool'
                      : 'Added to Customer Scratch Card Pool!',
                  type: SnackbarType.success,
                );
              }
            },
            child: Text(
              banner.isScratchReward
                  ? 'Remove from Scratch Card Rewards'
                  : 'Add to Scratch Card Rewards',
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () async {
              Navigator.pop(ctx);
              HapticFeedback.selectionClick();
              final repo = ref.read(promotionRepositoryProvider);
              final updatedMeta = Map<String, dynamic>.from(banner.metadata);
              updatedMeta['isStoryHighlight'] = !banner.isStoryHighlight;
              await repo.updatePromotion(banner.id, {
                'metadata': updatedMeta,
              });
              if (mounted) {
                ChawaSnackbar.show(
                  context,
                  message: banner.isStoryHighlight
                      ? 'Removed from Home Story Highlights'
                      : 'Featured in Home Story Highlights!',
                  type: SnackbarType.success,
                );
              }
            },
            child: Text(
              banner.isStoryHighlight
                  ? 'Remove from Home Story Highlights'
                  : 'Feature in Home Story Highlights',
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () async {
              Navigator.pop(ctx);
              HapticFeedback.selectionClick();
              final isCurrentlyActive = banner.status == PromotionStatus.active;
              final repo = ref.read(promotionRepositoryProvider);
              await repo.updatePromotion(banner.id, {
                'status': isCurrentlyActive ? 'draft' : 'active',
              });
              if (mounted) {
                ChawaSnackbar.show(
                  context,
                  message: isCurrentlyActive
                      ? 'Campaign Paused'
                      : 'Campaign Activated',
                  type: SnackbarType.success,
                );
              }
            },
            child: Text(
              banner.status == PromotionStatus.active
                  ? 'Pause Campaign'
                  : 'Activate Campaign',
            ),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () async {
              Navigator.pop(ctx);
              HapticFeedback.mediumImpact();
              final repo = ref.read(promotionRepositoryProvider);
              await repo.updatePromotion(banner.id, {'status': 'archived'});
              if (mounted) {
                ChawaSnackbar.show(
                  context,
                  message: 'Campaign archived & removed.',
                  type: SnackbarType.warning,
                );
              }
            },
            child: const Text('Delete Campaign'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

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
          'Promotions, Scratch & Stories',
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
              Icons.add_circle_outline_rounded,
              color: AppColors.primary,
              size: 24,
            ),
            tooltip: 'Add Promotion',
            onPressed: () {
              HapticFeedback.selectionClick();
              _showCreateDialog();
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: StreamBuilder<List<PromotionModel>>(
              stream:
                  ref.watch(promotionRepositoryProvider).streamPromotions(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CupertinoActivityIndicator(radius: 14),
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Text(
                        'Error: ${snapshot.error}',
                        style: const TextStyle(color: AppColors.destructive),
                      ),
                    ),
                  );
                }

                final banners = (snapshot.data ?? [])
                    .where((p) => p.status != PromotionStatus.archived)
                    .toList();

                if (banners.isEmpty) {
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
                            Icons.campaign_outlined,
                            size: 28,
                            color: context.colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'No active campaigns',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap + in the top bar to create a banner, scratch reward, or story highlight.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colors.textSecondary,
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
                  itemCount: banners.length,
                  separatorBuilder: (ctx, i) => const SizedBox(height: 14),
                  itemBuilder: (ctx, i) {
                    final banner = banners[i];
                    Color startColor = const Color(0xFF059669);
                    Color endColor = const Color(0xFF2563EB);

                    if (banner.colors.length >= 2) {
                      try {
                        startColor = Color(
                          int.parse(banner.colors[0].replaceAll('#', '0xFF')),
                        );
                        endColor = Color(
                          int.parse(banner.colors[1].replaceAll('#', '0xFF')),
                        );
                      } catch (_) {}
                    }

                    return Stack(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [startColor, endColor],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 0.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: startColor.withValues(alpha: 0.25),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.22),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      banner.status.name.toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.22),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      banner.ownerType == 'seller'
                                          ? 'SELLER VOUCHER'
                                          : 'PLATFORM CAMPAIGN',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (banner.isScratchReward)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF59E0B)
                                            .withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        '✨ SCRATCH CARD',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  if (banner.isStoryHighlight)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEC4899)
                                            .withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        '⭕ STORY HIGHLIGHT',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                banner.title,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                banner.subtitle,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (banner.couponCode != null) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '🎁 CODE: ${banner.couponCode} • Save ৳${banner.discountAmount.toInt()}',
                                    style: const TextStyle(
                                      color: Colors.amberAccent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: IconButton(
                            icon: const Icon(
                              Icons.more_horiz_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              _showOptionsSheet(banner);
                            },
                          ),
                        ),
                      ],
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
}
