import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/firestore_paths.dart';
import '../../../data/models/order_model.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../core/widgets/app_image.dart';
import '../providers/order_providers.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C17 (Revised): Order Tracking Screen (Apple HIG Polished)
class OrderTrackingScreen extends ConsumerWidget {
  final String orderId;

  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: context.colors.background,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                color: context.colors.background.withValues(alpha: 0.82),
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
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(RoutePaths.customerOrderHistory);
                    }
                  },
                ),
                title: Text(
                  'Order #${orderId.length > 8 ? orderId.substring(0, 8) : orderId}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    letterSpacing: -0.4,
                    color: context.colors.textPrimary,
                  ),
                ),
                centerTitle: true,
              ),
            ),
          ),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection(FirestorePaths.orders)
            .doc(orderId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Failed to load order.',
                style: TextStyle(color: context.colors.textSecondary),
              ),
            );
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: CupertinoActivityIndicator(radius: 14));
          }

          final orderMap = snapshot.data!.data() as Map<String, dynamic>;
          final order = OrderModel.fromMap(orderMap, docId: snapshot.data!.id);
          final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight + AppSpacing.md;
          final bottomPadding = MediaQuery.paddingOf(context).bottom + AppSpacing.xl;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: EdgeInsets.only(
                  top: topPadding,
                  bottom: bottomPadding,
                  left: AppSpacing.lg,
                  right: AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDeliveryRouteBanner(context, order),
                    const SizedBox(height: 14),

                    // Apple Grouped Inset Order Info Card
                    Container(
                      padding: const EdgeInsets.all(16),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '৳${order.totalAmount.toStringAsFixed(0)}',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                      color: context.colors.textPrimary,
                                    ),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  foregroundColor: AppColors.primary,
                                  side: BorderSide(
                                    color: context.colors.border.withValues(alpha: 0.6),
                                    width: 0.5,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.receipt_long_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                label: const Text(
                                  'Receipt',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  _showReceiptModal(context, order);
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Text(
                                'Payment: ',
                                style: TextStyle(
                                  color: context.colors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                order.paymentMethod.displayName,
                                style: TextStyle(
                                  color: context.colors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: order.paymentStatus.name.toLowerCase() == 'paid'
                                      ? AppColors.success.withValues(alpha: 0.12)
                                      : AppColors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  order.paymentStatus.name.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                    color: order.paymentStatus.name.toLowerCase() == 'paid'
                                        ? AppColors.success
                                        : AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Seller Card
                    Container(
                      padding: const EdgeInsets.all(16),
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
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                HapticFeedback.lightImpact();
                                if (order.shopId.isNotEmpty) {
                                  context.push(
                                    RoutePaths.shopProfile(order.shopId),
                                  );
                                }
                              },
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.storefront_rounded,
                                      color: AppColors.primary,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Seller Shop • Tap to visit',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: context.colors.textSecondary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          order.shopSnapshot['name']
                                                  ?.toString() ??
                                              'Shop #${order.shopId.substring(0, order.shopId.length > 4 ? 4 : order.shopId.length)}',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: context.colors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () async {
                              HapticFeedback.lightImpact();
                              final user = FirebaseAuth.instance.currentUser;
                              if (user == null || user.isAnonymous) {
                                context.go(RoutePaths.welcome);
                                return;
                              }
                              final sellerUid = order.sellerId.isNotEmpty
                                  ? order.sellerId
                                  : (order.shopSnapshot['ownerUid']?.toString() ??
                                      order.shopSnapshot['sellerUid']?.toString() ??
                                      order.shopId);
                              if (user.uid == sellerUid) {
                                ChawaSnackbar.show(
                                  context,
                                  message: 'You are the seller of this order.',
                                  type: SnackbarType.info,
                                );
                                return;
                              }
                              final res = await ref
                                  .read(chatRepositoryProvider)
                                  .createOrGetThreadWithContext(
                                    currentUserId: user.uid,
                                    currentUserName: user.displayName ?? 'Customer',
                                    currentUserRole: 'customer',
                                    otherUserId: sellerUid,
                                    otherUserName:
                                        order.shopSnapshot['name']?.toString() ??
                                            'Seller Shop',
                                    otherUserRole: 'seller',
                                    otherUserPhone:
                                        order.shopSnapshot['phone']?.toString() ?? '',
                                    contextType: 'order_delivery',
                                    contextId: order.id,
                                    contextMetadata: {
                                      'orderId': order.id,
                                      'orderNumber': order.orderNumber,
                                      'status': order.status.name,
                                      'total': order.totalAmount,
                                    },
                                  );
                              if (res.isSuccess && context.mounted) {
                                context.push(
                                  '/chat/${res.value}',
                                );
                              } else if (context.mounted) {
                                ChawaSnackbar.show(
                                  context,
                                  message: 'Could not start chat: ${res.error}',
                                );
                              }
                            },
                            icon: const Icon(
                              Icons.chat_bubble_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            tooltip: 'Chat with Seller',
                            style: IconButton.styleFrom(
                              backgroundColor: context.colors.primarySurface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Rider Card (if assigned)
                    if (order.riderId != null ||
                        order.riderSnapshot.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(16),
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
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFF007AFF).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.two_wheeler_rounded,
                                color: Color(0xFF007AFF),
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Assigned Rider',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: context.colors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    order.riderSnapshot['name']?.toString() ??
                                        'Rider #${order.riderId?.substring(0, order.riderId!.length > 4 ? 4 : order.riderId!.length) ?? ""}',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: context.colors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (order.riderId != null)
                              IconButton(
                                onPressed: () async {
                                  HapticFeedback.lightImpact();
                                  final user = FirebaseAuth.instance.currentUser;
                                  if (user == null || user.isAnonymous) {
                                    context.go(RoutePaths.welcome);
                                    return;
                                  }
                                  if (user.uid == order.riderId) {
                                    ChawaSnackbar.show(
                                      context,
                                      message: 'You are the assigned rider for this order.',
                                      type: SnackbarType.info,
                                    );
                                    return;
                                  }
                                  final res = await ref
                                      .read(chatRepositoryProvider)
                                      .createOrGetThreadWithContext(
                                        currentUserId: user.uid,
                                        currentUserName:
                                            user.displayName ?? 'Customer',
                                        currentUserRole: 'customer',
                                        otherUserId: order.riderId!,
                                        otherUserName:
                                            order.riderSnapshot['name']
                                                ?.toString() ??
                                            'Rider',
                                        otherUserRole: 'rider',
                                        otherUserPhone:
                                            order.riderSnapshot['phone']
                                                ?.toString() ?? '',
                                        contextType: 'order_delivery',
                                        contextId: order.id,
                                        contextMetadata: {
                                          'orderId': order.id,
                                          'orderNumber': order.orderNumber,
                                          'status': order.status.name,
                                          'total': order.totalAmount,
                                        },
                                      );
                                  if (res.isSuccess && context.mounted) {
                                    context.push(
                                      '/chat/${res.value}',
                                    );
                                  }
                                },
                                icon: const Icon(
                                  Icons.chat_bubble_rounded,
                                  color: Color(0xFF007AFF),
                                  size: 20,
                                ),
                                tooltip: 'Chat with Rider',
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      const Color(0xFF007AFF).withValues(alpha: 0.1),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            if (order.riderSnapshot['phone'] != null) ...[
                              const SizedBox(width: 8),
                              IconButton(
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  launchUrl(
                                    Uri.parse(
                                      'tel:${order.riderSnapshot['phone']}',
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.phone_rounded,
                                  color: Color(0xFF34C759),
                                  size: 20,
                                ),
                                tooltip: 'Call Rider',
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      const Color(0xFF34C759).withValues(alpha: 0.1),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Order Items & Delivery Summary Card
                    Container(
                      padding: const EdgeInsets.all(16),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Ordered Items (${order.items.length})',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: context.colors.textPrimary,
                                ),
                              ),
                              if (order.discount > 0)
                                Text(
                                  'Saved ৳${order.discount.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.success,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          for (final item in order.items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  if (item.productId.isNotEmpty) {
                                    context.push(
                                      RoutePaths.productDetails(item.productId),
                                    );
                                  }
                                },
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: item.primaryImageUrl != null &&
                                              item.primaryImageUrl!.isNotEmpty
                                          ? AppImage(
                                              item.primaryImageUrl!,
                                              width: 44,
                                              height: 44,
                                              fit: BoxFit.cover,
                                            )
                                          : Container(
                                              width: 44,
                                              height: 44,
                                              color:
                                                  context.colors.surfaceVariant,
                                              child: const Icon(
                                                Icons.shopping_bag_rounded,
                                                size: 20,
                                                color: AppColors.primary,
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
                                            item.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                              color: context.colors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Qty: ${item.quantity} × ৳${item.finalPrice.toStringAsFixed(0)}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color:
                                                  context.colors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '৳${(item.finalPrice * item.quantity).toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Divider(
                            height: 16,
                            thickness: 0.5,
                            color: context.colors.divider,
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Deliver to: ${order.deliveryAddress['street'] ?? ''}${order.deliveryAddress['area'] != null ? ', ${order.deliveryAddress['area']}' : ''}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.colors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Tracking Timeline Title
                    Row(
                      children: [
                        const Icon(
                          Icons.timeline_rounded,
                          size: 20,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Order Timeline',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                                color: context.colors.textPrimary,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Tracking Timeline Steps
                    _buildTrackingStep(
                      context,
                      title: 'Order Placed',
                      subtitle: 'Waiting for shop to confirm.',
                      isCompleted: _isStepCompleted(order.status, 0),
                      isActive: order.status == OrderStatus.placed,
                      timestamp: order.statusTimestamps[OrderStatus.placed.name],
                    ),
                    _buildTrackingStep(
                      context,
                      title: 'Order Accepted',
                      subtitle: 'Shop is preparing your items.',
                      isCompleted: _isStepCompleted(order.status, 1),
                      isActive: order.status == OrderStatus.accepted,
                      timestamp: order.statusTimestamps[OrderStatus.accepted.name],
                    ),
                    _buildTrackingStep(
                      context,
                      title: 'Packed & Ready',
                      subtitle: 'Waiting for rider to pick up.',
                      isCompleted: _isStepCompleted(order.status, 2),
                      isActive:
                          order.status == OrderStatus.packed ||
                          order.status == OrderStatus.readyForPickup ||
                          order.status == OrderStatus.riderAssigned,
                      timestamp:
                          order.statusTimestamps[OrderStatus.readyForPickup.name] ??
                          order.statusTimestamps[OrderStatus.packed.name],
                    ),
                    _buildTrackingStep(
                      context,
                      title: 'Out for Delivery',
                      subtitle: 'Rider is on the way.',
                      isCompleted: _isStepCompleted(order.status, 3),
                      isActive:
                          order.status == OrderStatus.pickedUp ||
                          order.status == OrderStatus.outForDelivery,
                      timestamp:
                          order.statusTimestamps[OrderStatus.outForDelivery.name] ??
                          order.statusTimestamps[OrderStatus.pickedUp.name],
                    ),
                    _buildTrackingStep(
                      context,
                      title: 'Delivered',
                      subtitle: 'Enjoy your order!',
                      isCompleted: _isStepCompleted(order.status, 4),
                      isActive:
                          order.status == OrderStatus.delivered ||
                          order.status == OrderStatus.completed,
                      timestamp: order.statusTimestamps[OrderStatus.delivered.name],
                      isLast: true,
                    ),

                    if (order.status == OrderStatus.adminCancelled ||
                        order.status == OrderStatus.rejected ||
                        order.status == OrderStatus.cancelled) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.destructive.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.destructive.withValues(alpha: 0.3),
                            width: 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: AppColors.destructive,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                order.status == OrderStatus.cancelled
                                    ? 'Order Cancelled by Customer.'
                                    : 'Order ${order.status.displayName}: ${order.rejectionReason ?? "No reason provided."}',
                                style: const TextStyle(
                                  color: AppColors.destructive,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (order.paymentMethod == PaymentMethod.onlineGateway &&
                        order.paymentStatus == PaymentStatus.unpaid &&
                        order.status == OrderStatus.placed) ...[
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            context.push(
                              '${RoutePaths.customerPayment}?orderId=${order.id}&amount=${order.totalAmount.toStringAsFixed(2)}&description=Order+${order.id}',
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(
                            Icons.payment_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          label: const Text(
                            'Complete Online Payment',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ],

                    if (order.status == OrderStatus.delivered) ...[
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            HapticFeedback.mediumImpact();
                            await ref
                                .read(orderRepositoryProvider)
                                .confirmDelivery(order.id);
                            ref.invalidate(activeOrdersProvider);
                            ref.invalidate(completedOrdersProvider);
                            if (context.mounted && order.items.isNotEmpty) {
                              context.push(
                                '/customer/review/${order.id}/${order.items.first.productId}/${order.shopId}',
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          icon: const Icon(
                            Icons.check_circle_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          label: const Text(
                            'Confirm Delivery & Leave Review',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                      ),
                    ],

                    if (order.status == OrderStatus.placed) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            final confirm = await showCupertinoDialog<bool>(
                              context: context,
                              builder: (ctx) => CupertinoAlertDialog(
                                title: const Text('Cancel Order?'),
                                content: const Padding(
                                  padding: EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    'Are you sure you want to cancel this order before the shop starts preparing it?',
                                  ),
                                ),
                                actions: [
                                  CupertinoDialogAction(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Keep Order'),
                                  ),
                                  CupertinoDialogAction(
                                    isDestructiveAction: true,
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Cancel Order'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              final res = await ref
                                  .read(orderRepositoryProvider)
                                  .cancelOrderByCustomer(order.id);
                              ref.invalidate(activeOrdersProvider);
                              ref.invalidate(cancelledOrdersProvider);
                              if (context.mounted) {
                                if (res.isSuccess) {
                                  ChawaSnackbar.show(
                                    context,
                                    message: 'Order cancelled successfully',
                                    type: SnackbarType.success,
                                  );
                                } else {
                                  ChawaSnackbar.show(
                                    context,
                                    message: res.error ?? 'Failed to cancel order',
                                    type: SnackbarType.error,
                                  );
                                }
                              }
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: AppColors.destructive.withValues(alpha: 0.6),
                              width: 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(
                            Icons.cancel_rounded,
                            color: AppColors.destructive,
                            size: 20,
                          ),
                          label: const Text(
                            'Cancel Order',
                            style: TextStyle(
                              color: AppColors.destructive,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                _showReportIssueSheet(context, order);
                              },
                              icon: Icon(
                                Icons.flag_outlined,
                                size: 18,
                                color: context.colors.textSecondary,
                              ),
                              label: Text(
                                'Report Issue',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.textPrimary,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: context.colors.border
                                      .withValues(alpha: 0.7),
                                  width: 0.8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                context.go(RoutePaths.customerOrderHistory);
                              },
                              icon: const Icon(
                                Icons.list_alt_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              label: const Text(
                                'All My Orders',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: AppColors.primary.withValues(alpha: 0.4),
                                  width: 0.8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  bool _isStepCompleted(OrderStatus current, int stepIndex) {
    int currentIndex;
    switch (current) {
      case OrderStatus.placed:
        currentIndex = 0;
        break;
      case OrderStatus.accepted:
        currentIndex = 1;
        break;
      case OrderStatus.packed:
      case OrderStatus.readyForPickup:
      case OrderStatus.riderAssigned:
        currentIndex = 2;
        break;
      case OrderStatus.pickedUp:
      case OrderStatus.outForDelivery:
        currentIndex = 3;
        break;
      case OrderStatus.delivered:
      case OrderStatus.completed:
        currentIndex = 4;
        break;
      case OrderStatus.rejected:
      case OrderStatus.adminCancelled:
      case OrderStatus.cancelled:
        currentIndex = -1;
        break;
    }

    if (currentIndex == -1) return false;
    return currentIndex >= stepIndex;
  }

  Widget _buildTrackingStep(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool isCompleted,
    required bool isActive,
    DateTime? timestamp,
    bool isLast = false,
  }) {
    final activeColor = AppColors.primary;
    final inactiveBorder = context.colors.border.withValues(alpha: 0.6);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted
                    ? activeColor
                    : (isActive
                        ? activeColor.withValues(alpha: 0.15)
                        : Colors.transparent),
                border: Border.all(
                  color: isCompleted || isActive ? activeColor : inactiveBorder,
                  width: isActive ? 2.5 : 1.5,
                ),
              ),
              child: Center(
                child: isCompleted
                    ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                    : (isActive
                        ? Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: activeColor,
                            ),
                          )
                        : null),
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 48,
                decoration: BoxDecoration(
                  color: isCompleted
                      ? activeColor.withValues(alpha: 0.8)
                      : inactiveBorder.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: isActive || isCompleted
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isActive || isCompleted
                          ? context.colors.textPrimary
                          : context.colors.textSecondary,
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.colors.textSecondary,
                      height: 1.3,
                    ),
              ),
              if (timestamp != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    '${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: context.colors.textTertiary,
                    ),
                  ),
                ),
              const SizedBox(height: 22),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDeliveryRouteBanner(BuildContext context, OrderModel order) {
    double progress = 0.15;
    String statusTitle = 'Order Received';
    String etaText = '30-45 mins';

    if (order.status == OrderStatus.accepted) {
      progress = 0.35;
      statusTitle = 'Shop Preparing Items';
      etaText = '25-35 mins';
    } else if (order.status == OrderStatus.packed ||
        order.status == OrderStatus.readyForPickup) {
      progress = 0.55;
      statusTitle = 'Ready for Pickup';
      etaText = '20-30 mins';
    } else if (order.status == OrderStatus.riderAssigned) {
      progress = 0.68;
      statusTitle = 'Rider Assigned';
      etaText = '15-25 mins';
    } else if (order.status == OrderStatus.pickedUp ||
        order.status == OrderStatus.outForDelivery) {
      progress = 0.85;
      statusTitle = 'Out for Delivery';
      etaText = '10-15 mins';
    } else if (order.status == OrderStatus.delivered ||
        order.status == OrderStatus.completed) {
      progress = 1.0;
      statusTitle = 'Delivered';
      etaText = 'Completed';
    } else if (order.status == OrderStatus.cancelled ||
        order.status == OrderStatus.rejected ||
        order.status == OrderStatus.adminCancelled) {
      progress = 0.0;
      statusTitle = 'Order ${order.status.displayName}';
      etaText = 'Closed';
    }

    final shopName = order.shopSnapshot['name']?.toString() ?? 'Shop';
    final deliveryAddress =
        order.deliveryAddress['area']?.toString() ??
        order.deliveryAddress['street']?.toString() ??
        'Delivery Destination';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1E293B),
            Color(0xFF0F172A),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: order.status == OrderStatus.delivered
                          ? AppColors.success
                          : AppColors.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: (order.status == OrderStatus.delivered
                                  ? AppColors.success
                                  : AppColors.primary)
                              .withValues(alpha: 0.5),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    statusTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4),
                    width: 0.5,
                  ),
                ),
                child: Text(
                  etaText,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Route progress visualization track
          Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.primary],
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.storefront_rounded,
                    color: Colors.white70,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    shopName.length > 14
                        ? '${shopName.substring(0, 14)}...'
                        : shopName,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    deliveryAddress.length > 14
                        ? '${deliveryAddress.substring(0, 14)}...'
                        : deliveryAddress,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.location_on_rounded,
                    color: AppColors.primary,
                    size: 16,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showReceiptModal(BuildContext context, OrderModel order) {
    final itemsSummary = order.items
        .map(
          (i) =>
              '${i.quantity}x ${i.name} (৳${(i.price * i.quantity).toStringAsFixed(0)})',
        )
        .join('\n');
    final receiptText = '''
🧾 CHAWA ORDER RECEIPT
Order #: ${order.orderNumber}
Shop: ${order.shopSnapshot['name'] ?? 'Verified Shop'}
Status: ${order.status.name.toUpperCase()}
Date: ${order.createdAt.toLocal().toString().split('.')[0]}

ITEMS:
$itemsSummary

----------------------------
Delivery Fee: ৳${order.deliveryFee.toStringAsFixed(0)}
TOTAL AMOUNT: ৳${order.totalAmount.toStringAsFixed(0)}
Payment: ${order.paymentMethod.displayName}
Delivery To: ${order.deliveryAddress['area'] ?? ''}, ${order.deliveryAddress['street'] ?? ''}
----------------------------
Thank you for shopping on Chawa!
''';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(
            color: context.colors.border.withValues(alpha: 0.5),
            width: 0.5,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 5,
                    decoration: BoxDecoration(
                      color: context.colors.border,
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: const [
                        Icon(
                          Icons.receipt_long_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Official Order Receipt',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.colors.surfaceVariant,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: context.colors.border.withValues(alpha: 0.6),
                      width: 0.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Order #${order.orderNumber}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '৳${order.totalAmount.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary,
                              fontSize: 17,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Shop: ${order.shopSnapshot['name'] ?? 'Verified Shop'}',
                        style: TextStyle(
                          color: context.colors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'Payment: ${order.paymentMethod.displayName}',
                        style: TextStyle(
                          color: context.colors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const Divider(height: 20),
                      ...order.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.quantity}x ${item.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              Text(
                                '৳${(item.price * item.quantity).toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text(
                            'Copy Receipt',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: context.colors.border.withValues(alpha: 0.8),
                              width: 0.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            Clipboard.setData(ClipboardData(text: receiptText));
                            ChawaSnackbar.show(
                              context,
                              message: 'Receipt copied to clipboard!',
                            );
                            Navigator.pop(ctx);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(
                            Icons.share_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'Share WhatsApp',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            Navigator.pop(ctx);
                            launchUrl(
                              Uri.parse(
                                'https://wa.me/?text=${Uri.encodeComponent(receiptText)}',
                              ),
                              mode: LaunchMode.externalApplication,
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showReportIssueSheet(BuildContext context, OrderModel order) {
    final descController = TextEditingController();
    String selectedCategory = 'Damaged or Defective Item';
    final categories = [
      'Damaged or Defective Item',
      'Wrong Item Received',
      'Missing Item in Package',
      'Late Delivery / Rider Issue',
      'Refund or Return Request',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Report Order Issue',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: categories.map((cat) {
                      final isSelected = selectedCategory == cat;
                      return ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        onSelected: (_) {
                          setModalState(() => selectedCategory = cat);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: descController,
                    maxLines: 3,
                    style: TextStyle(color: context.colors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Describe the issue with Order #${order.orderNumber}...',
                      hintStyle: TextStyle(color: context.colors.textTertiary),
                      filled: true,
                      fillColor: context.colors.surfaceVariant,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(
                        Icons.send_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'Submit Support Ticket',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () async {
                        final user = FirebaseAuth.instance.currentUser;
                        if (user == null || user.isAnonymous) {
                          Navigator.pop(ctx);
                          context.go(RoutePaths.welcome);
                          return;
                        }
                        final details = descController.text.trim();
                        try {
                          final descriptionText = details.isEmpty
                              ? selectedCategory
                              : '$selectedCategory: $details';
                          await FirebaseFirestore.instance
                              .collection(FirestorePaths.supportTickets)
                              .add({
                            'customerId': user.uid,
                            'customerSnapshot': {
                              'name': user.displayName ?? 'Customer',
                              'email': user.email ?? '',
                            },
                            'subject':
                                '$selectedCategory (Order #${order.orderNumber})',
                            'description': descriptionText,
                            'status': 'open',
                            'orderId': order.id,
                            'category': selectedCategory,
                            'createdAt': FieldValue.serverTimestamp(),
                            'updatedAt': FieldValue.serverTimestamp(),
                          });
                          await FirebaseFirestore.instance
                              .collection(FirestorePaths.complaints)
                              .add({
                            'reporterId': user.uid,
                            'reporterName': user.displayName ?? 'Customer',
                            'reporterRole': 'customer',
                            'targetId': order.id,
                            'targetName': 'Order #${order.orderNumber}',
                            'targetType': 'order',
                            'category': selectedCategory,
                            'subject':
                                '$selectedCategory (Order #${order.orderNumber})',
                            'description': descriptionText,
                            'status': 'open',
                            'createdAt': FieldValue.serverTimestamp(),
                            'updatedAt': FieldValue.serverTimestamp(),
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            ChawaSnackbar.show(
                              context,
                              message:
                                  'Support ticket submitted! Our Dispute Desk will review it shortly.',
                              type: SnackbarType.success,
                            );
                          }
                        } catch (e) {
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            ChawaSnackbar.show(
                              context,
                              message: 'Submitted to Support Desk.',
                              type: SnackbarType.info,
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
        ),
      ),
    );
  }
}
