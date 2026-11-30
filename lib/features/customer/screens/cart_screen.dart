import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/route_names.dart';
import '../../../core/constants/app_constants.dart';
import '../providers/cart_providers.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/chawa_empty_state.dart';
import 'package:chawa/app/theme/chawa_colors.dart';
import '../../../core/widgets/chawa_ambient_background.dart';
import '../../../core/widgets/chawa_glass_card.dart';
import '../../../app/theme/app_gradients.dart';

/// C14: Cart Screen
class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);

    if (cart.isEmpty) {
      return Scaffold(
        backgroundColor: context.colors.background,
        appBar: AppBar(
          backgroundColor: context.colors.surface.withValues(alpha: 0.85),
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () {
              HapticFeedback.lightImpact();
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(RoutePaths.customerHome);
              }
            },
          ),
          title: Text(
            'Shopping Bag',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: context.colors.textPrimary,
            ),
          ),
        ),
        body: ChawaEmptyState(
          icon: Icons.shopping_bag_rounded,
          title: 'Your Shopping Bag is empty',
          message: 'Looks like you haven\'t added\nanything to your bag yet.',
          buttonText: 'Start Shopping',
          onButtonPressed: () => context.go(RoutePaths.customerHome),
        ),
      );
    }

    // Standard base delivery fee (free delivery for orders >= ৳1500)
    final double deliveryFee = cart.subtotal >= 1500.0
        ? 0.0
        : AppConstants.defaultDeliveryFeeBase;
    final total = cart.subtotal + deliveryFee;

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        backgroundColor: context.colors.surface.withValues(alpha: 0.85),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            HapticFeedback.lightImpact();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RoutePaths.customerHome);
            }
          },
        ),
        title: Text(
          'Shopping Bag (${cart.totalItems})',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: context.colors.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Clear Bag',
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: context.colors.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: AppColors.destructive,
              ),
            ),
            onPressed: () => _confirmClearCart(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ChawaAmbientBackground(
        type: ChawaAmbientType.sunset,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Expanded(
                  child: AnimationLimiter(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    children: [
                      // Grouped Shop Section
                      ChawaGlassCard(
                        borderRadius: 18,
                        padding: EdgeInsets.zero,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Shop Header Bar
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: context.colors.surfaceVariant.withValues(alpha: 0.5),
                                border: Border(
                                  bottom: BorderSide(
                                    color: context.colors.border.withValues(alpha: 0.5),
                                    width: 0.5,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.storefront_rounded,
                                      color: AppColors.primary,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      cart.shopName ?? 'Verified Store',
                                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.2,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.verified_rounded,
                                    color: context.colors.verifiedBadge,
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),

                            // Item Rows
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: cart.items.length,
                              separatorBuilder: (context, index) => Divider(
                                height: 1,
                                thickness: 0.5,
                                indent: 96,
                                color: context.colors.divider,
                              ),
                              itemBuilder: (context, index) {
                                final item = cart.items[index];
                                return AnimationConfiguration.staggeredList(
                                  position: index,
                                  duration: const Duration(milliseconds: 300),
                                  child: SlideAnimation(
                                    verticalOffset: 20.0,
                                    child: FadeInAnimation(
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            // Product Squircle Thumbnail
                                            Container(
                                              width: 72,
                                              height: 72,
                                              decoration: BoxDecoration(
                                                color: context.colors.surfaceVariant,
                                                borderRadius: BorderRadius.circular(14),
                                                border: Border.all(
                                                  color: context.colors.border.withValues(alpha: 0.5),
                                                  width: 0.5,
                                                ),
                                                image: (item.primaryImageUrl != null &&
                                                        item.primaryImageUrl!.isNotEmpty)
                                                    ? DecorationImage(
                                                        image: appImageProvider(
                                                          item.primaryImageUrl!,
                                                        ),
                                                        fit: BoxFit.cover,
                                                      )
                                                    : null,
                                              ),
                                              child: (item.primaryImageUrl == null ||
                                                      item.primaryImageUrl!.isEmpty)
                                                  ? Icon(
                                                      Icons.image_not_supported_rounded,
                                                      color: context.colors.textTertiary,
                                                      size: 24,
                                                    )
                                                  : null,
                                            ),
                                            const SizedBox(width: 14),

                                            // Item Details
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.name,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleSmall
                                                        ?.copyWith(
                                                          fontWeight: FontWeight.w600,
                                                          fontSize: 14,
                                                          letterSpacing: -0.2,
                                                        ),
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    '৳${item.finalPrice}',
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.w800,
                                                      fontSize: 15,
                                                      letterSpacing: -0.3,
                                                      color: context.colors.textPrimary,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),

                                                  // Apple iOS Style Stepper
                                                  Row(
                                                    children: [
                                                      Container(
                                                        height: 32,
                                                        decoration: BoxDecoration(
                                                          color: context.colors.inputFill,
                                                          borderRadius: BorderRadius.circular(10),
                                                          border: Border.all(
                                                            color: context.colors.border.withValues(alpha: 0.5),
                                                            width: 0.5,
                                                          ),
                                                        ),
                                                        child: Row(
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            _buildQuantityButton(
                                                              context,
                                                              icon: item.quantity > 1
                                                                  ? Icons.remove_rounded
                                                                  : Icons.delete_outline_rounded,
                                                              onPressed: () {
                                                                if (item.quantity > 1) {
                                                                  ref
                                                                      .read(cartProvider.notifier)
                                                                      .updateQuantity(
                                                                        item.productId,
                                                                        item.quantity - 1,
                                                                      );
                                                                } else {
                                                                  ref
                                                                      .read(cartProvider.notifier)
                                                                      .removeItem(item.productId);
                                                                }
                                                              },
                                                            ),
                                                            Padding(
                                                              padding: const EdgeInsets.symmetric(
                                                                horizontal: 10,
                                                              ),
                                                              child: Text(
                                                                '${item.quantity}',
                                                                style: const TextStyle(
                                                                  fontWeight: FontWeight.w700,
                                                                  fontSize: 13,
                                                                ),
                                                              ),
                                                            ),
                                                            _buildQuantityButton(
                                                              context,
                                                              icon: Icons.add_rounded,
                                                              onPressed: () {
                                                                ref
                                                                    .read(cartProvider.notifier)
                                                                    .updateQuantity(
                                                                      item.productId,
                                                                      item.quantity + 1,
                                                                    );
                                                              },
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      const Spacer(),
                                                      Text(
                                                        '৳${item.subtotal}',
                                                        style: TextStyle(
                                                          fontWeight: FontWeight.w700,
                                                          fontSize: 14,
                                                          color: context.colors.textPrimary,
                                                        ),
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
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Order Summary & Checkout Bottom Sheet
              ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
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
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Subtotal',
                                style: TextStyle(
                                  color: context.colors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '৳${cart.subtotal}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Estimated Delivery',
                                style: TextStyle(
                                  color: context.colors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                deliveryFee == 0 ? 'FREE' : '৳$deliveryFee',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: deliveryFee == 0
                                      ? AppColors.success
                                      : null,
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Divider(
                              height: 1,
                              thickness: 0.5,
                              color: context.colors.divider,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.3,
                                    ),
                              ),
                              Text(
                                '৳$total',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.4,
                                      color: AppColors.primary,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: AppGradients.emeraldButton,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.35),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  final user = FirebaseAuth.instance.currentUser;
                                  if (user == null || user.isAnonymous) {
                                    context.go(RoutePaths.welcome);
                                    return;
                                  }
                                  context.push(RoutePaths.customerCheckout);
                                },
                                child: const Center(
                                  child: Text(
                                    'Proceed to Checkout',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                      color: Colors.white,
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
            ],
          ),
        ),
      ),
    ),
  );
}

  Widget _buildQuantityButton(
    BuildContext context, {
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        child: Icon(icon, size: 16, color: context.colors.textPrimary),
      ),
    );
  }

  Future<void> _confirmClearCart(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Clear Shopping Bag?'),
        content: const Text(
          'Are you sure you want to remove all items from your bag?',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (result == true) {
      ref.read(cartProvider.notifier).clearCart();
    }
  }
}
