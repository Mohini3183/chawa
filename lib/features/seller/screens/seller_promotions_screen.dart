import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/promotion_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/promotion_repository.dart';

/// S19: Seller Promotions, Vouchers, Scratch Rewards & Story Highlights Screen
class SellerPromotionsScreen extends ConsumerWidget {
  const SellerPromotionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUid = ref.watch(authStateProvider).valueOrNull?.uid;

    return Scaffold(
      backgroundColor: context.colors.background,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: AppBar(
              backgroundColor: context.colors.surface.withValues(alpha: 0.8),
              elevation: 0,
              centerTitle: true,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 20,
                  color: context.colors.textPrimary,
                ),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(RoutePaths.sellerDashboard);
                  }
                },
              ),
              title: Text(
                'Promotions & Scratch Rewards',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                  color: context.colors.textPrimary,
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(0.5),
                child: Container(
                  color: context.colors.border.withValues(alpha: 0.5),
                  height: 0.5,
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: true,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              children: [
                // Header Boost Banner
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF5E2B97), Color(0xFF8B5CF6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF5E2B97).withValues(alpha: 0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'BOOST YOUR SALES',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Shop Vouchers, Scratch Cards & Story Highlights',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: Colors.white,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Create shop coupons that customers can win via post-order Scratch Cards, discover in Home Story Highlights, and redeem at Checkout.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Custom Shop Vouchers & Scratch Card Rewards Section
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    'CREATE SHOP VOUCHER & SCRATCH CARD REWARD',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: context.colors.textSecondary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: context.colors.border.withValues(alpha: 0.5),
                      width: 0.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.card_giftcard_rounded,
                              color: AppColors.primary,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Create Shop Coupon & Scratch Reward',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Set discount codes for Scratch Cards, Stories & Checkout',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _showCreateVoucherModal(context, ref),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text(
                            'Create New Voucher / Scratch Reward',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(
                              color: AppColors.primary,
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Live list of Seller's own created vouchers
                if (currentUid != null) ...[
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      'MY SHOP VOUCHERS & SCRATCH REWARDS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ),
                  StreamBuilder<List<PromotionModel>>(
                    stream: ref
                        .watch(promotionRepositoryProvider)
                        .streamSellerVouchers(currentUid),
                    builder: (context, snapshot) {
                      final vouchers = snapshot.data ?? [];
                      if (vouchers.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color:
                                  context.colors.border.withValues(alpha: 0.5),
                              width: 0.5,
                            ),
                          ),
                          child: Text(
                            'No custom shop vouchers created yet. Tap "Create New Voucher" above to launch your first Scratch Card or Story Highlight coupon!',
                            style: TextStyle(
                              fontSize: 13,
                              color: context.colors.textSecondary,
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: vouchers.map((v) {
                          final isActive = v.status == PromotionStatus.active;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: context.colors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isActive
                                    ? AppColors.primary.withValues(alpha: 0.45)
                                    : context.colors.border
                                        .withValues(alpha: 0.5),
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    v.couponCode ?? 'PROMO',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Save ৳${v.discountAmount.toInt()} • ${v.title}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: context.colors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Wrap(
                                        spacing: 6,
                                        children: [
                                          if (v.isScratchReward)
                                            const Text(
                                              '✨ Scratch Card',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFFD97706),
                                              ),
                                            ),
                                          if (v.isStoryHighlight)
                                            const Text(
                                              '⭕ Story Highlight',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFFDB2777),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete Voucher',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.destructive,
                                    size: 20,
                                  ),
                                  onPressed: () async {
                                    await ref
                                        .read(promotionRepositoryProvider)
                                        .updatePromotion(
                                          v.id,
                                          {'status': 'archived'},
                                        );
                                    if (context.mounted) {
                                      ChawaSnackbar.show(
                                        context,
                                        message: 'Voucher archived.',
                                        type: SnackbarType.info,
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],

                const SizedBox(height: 26),

                // Active Platform Campaigns Section
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    'ACTIVE PLATFORM CAMPAIGNS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: context.colors.textSecondary,
                    ),
                  ),
                ),

                StreamBuilder<List<PromotionModel>>(
                  stream: ref
                      .watch(promotionRepositoryProvider)
                      .streamPromotions(
                        targetRole: 'seller',
                        ownerId: currentUid,
                      ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24.0),
                        child: Center(
                          child: CupertinoActivityIndicator(radius: 12),
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.destructive.withValues(alpha: 0.3),
                            width: 0.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'Error: ${snapshot.error}',
                            style: const TextStyle(
                              color: AppColors.destructive,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }

                    final promotions = snapshot.data ?? [];
                    final activePromos = promotions
                        .where((p) => p.status == PromotionStatus.active)
                        .toList();

                    if (activePromos.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 36,
                          horizontal: 20,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: context.colors.border.withValues(alpha: 0.5),
                            width: 0.5,
                          ),
                        ),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.campaign_rounded,
                                size: 40,
                                color: context.colors.textSecondary
                                    .withValues(alpha: 0.4),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'No active platform campaigns at the moment.\nCheck back soon!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: context.colors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: activePromos.map((promo) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: _buildCampaignCard(
                            context,
                            title: promo.title,
                            subtitle: promo.subtitle,
                            badgeText:
                                promo.metadata['badgeText'] ??
                                    'OPEN FOR ENROLLMENT',
                            badgeColor: const Color(0xFF34C759),
                            icon: Icons.campaign_rounded,
                            iconColor: const Color(0xFFFF9500),
                            onEnroll: () =>
                                _showEnrollModal(context, promo.title),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCampaignCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String badgeText,
    required Color badgeColor,
    required IconData icon,
    required Color iconColor,
    bool isJoined = false,
    required VoidCallback onEnroll,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isJoined
              ? badgeColor.withValues(alpha: 0.5)
              : context.colors.border.withValues(alpha: 0.5),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: onEnroll,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  minimumSize: Size.zero,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Enroll Now',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEnrollModal(BuildContext context, String campaignName) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text('Enroll in $campaignName'),
        content: const Padding(
          padding: EdgeInsets.only(top: 8.0),
          child: Text(
            'By enrolling, you agree to offer the specified campaign discount on at least 3 active products from your catalog.',
            style: TextStyle(fontSize: 13),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.pop(ctx);
              ChawaSnackbar.show(
                context,
                message: 'Successfully enrolled in $campaignName!',
                type: SnackbarType.success,
              );
            },
            child: const Text('Confirm Enrollment'),
          ),
        ],
      ),
    );
  }

  void _showCreateVoucherModal(BuildContext context, WidgetRef ref) {
    final titleController = TextEditingController();
    final codeController = TextEditingController();
    final discountController = TextEditingController(text: '50');
    bool isScratchReward = true;
    bool isStoryHighlight = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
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
                        'Create Shop Voucher & Scratch Reward',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      CupertinoTextField(
                        controller: titleController,
                        placeholder: 'Offer Title (e.g. Loyal Customer Bonus)',
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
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
                              placeholder: 'Voucher Code (e.g. EID50)',
                              textCapitalization: TextCapitalization.characters,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              style:
                                  TextStyle(color: context.colors.textPrimary),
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
                              placeholder: 'Discount (৳)',
                              keyboardType: TextInputType.number,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              style:
                                  TextStyle(color: context.colors.textPrimary),
                              decoration: BoxDecoration(
                                color: context.colors.surfaceVariant,
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeTrackColor: AppColors.primary,
                        title: Text(
                          'Enable as Post-Order Scratch Card Reward',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          'Customers ordering from your shop can win this coupon on their Scratch Card',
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
                          'Feature in Customer Home Story Highlights',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        value: isStoryHighlight,
                        onChanged: (val) =>
                            setSheetState(() => isStoryHighlight = val),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () async {
                            final code =
                                codeController.text.trim().toUpperCase();
                            final discount = double.tryParse(
                                  discountController.text.trim(),
                                ) ??
                                0.0;
                            if (code.isEmpty || discount <= 0) {
                              ChawaSnackbar.show(
                                context,
                                message:
                                    'Please enter a valid voucher code and discount amount.',
                                type: SnackbarType.warning,
                              );
                              return;
                            }

                            SoundService.playTap(ref);
                            final uid =
                                ref.read(authStateProvider).valueOrNull?.uid ??
                                    'seller';
                            final now = DateTime.now();
                            final title = titleController.text.trim().isEmpty
                                ? '৳${discount.toInt()} Shop Discount'
                                : titleController.text.trim();

                            final voucher = PromotionModel(
                              id: '',
                              title: title,
                              subtitle:
                                  'Use code $code at checkout to save ৳${discount.toInt()}',
                              targetRole: 'customer',
                              status: PromotionStatus.active,
                              colors: const ['#059669', '#10B981'],
                              createdAt: now,
                              updatedAt: now,
                              startDate:
                                  now.subtract(const Duration(minutes: 1)),
                              ownerId: uid,
                              ownerType: 'seller',
                              metadata: {
                                'couponCode': code,
                                'discountAmount': discount,
                                'discountType': 'fixed',
                                'isScratchReward': isScratchReward,
                                'isStoryHighlight': isStoryHighlight,
                              },
                            );

                            Navigator.pop(ctx);
                            final res = await ref
                                .read(promotionRepositoryProvider)
                                .createPromotion(voucher);
                            if (context.mounted) {
                              if (res.isSuccess) {
                                ChawaSnackbar.show(
                                  context,
                                  message:
                                      'Shop Voucher $code (৳${discount.toInt()} OFF) published!',
                                  type: SnackbarType.success,
                                );
                              } else {
                                ChawaSnackbar.show(
                                  context,
                                  message: res.error ?? 'Failed to save voucher',
                                  type: SnackbarType.error,
                                );
                              }
                            }
                          },
                          child: const Text(
                            'Save & Activate Voucher',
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
}
