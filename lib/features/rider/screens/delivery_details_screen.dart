import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../data/models/order_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../data/repositories/chat_repository.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

final deliveryDetailsProvider = FutureProvider.autoDispose
    .family<OrderModel, String>((ref, orderId) async {
      final repo = ref.watch(orderRepositoryProvider);
      final result = await repo.getOrder(orderId);
      if (result.isFailure) throw Exception(result.error);
      return result.value!;
    });

/// R4: Delivery Details Screen (Polished to Apple HIG)
/// Shows pickup area, delivery area, estimated fee, item count, and Accept button.
class DeliveryDetailsScreen extends ConsumerStatefulWidget {
  final String orderId;

  const DeliveryDetailsScreen({super.key, required this.orderId});

  @override
  ConsumerState<DeliveryDetailsScreen> createState() =>
      _DeliveryDetailsScreenState();
}

class _DeliveryDetailsScreenState extends ConsumerState<DeliveryDetailsScreen> {
  bool _isAccepting = false;

  Future<void> _acceptOrder(OrderModel order) async {
    setState(() => _isAccepting = true);
    final userResult = await ref
        .read(authRepositoryProvider)
        .getCurrentUserProfile();
    if (userResult.isFailure || userResult.value == null) {
      if (mounted) {
        setState(() => _isAccepting = false);
        ChawaSnackbar.show(
          context,
          message: 'Failed to retrieve rider credentials.',
          type: SnackbarType.error,
        );
      }
      return;
    }

    final repo = ref.read(orderRepositoryProvider);
    final result = await repo.assignRiderToOrder(order.id, userResult.value!);

    if (mounted) {
      setState(() => _isAccepting = false);
      if (result.isSuccess) {
        ChawaSnackbar.show(
          context,
          message: 'Order accepted! Heading to active delivery.',
          type: SnackbarType.success,
        );
        context.go(RoutePaths.riderActiveDelivery);
      } else {
        ChawaSnackbar.show(
          context,
          message: result.error ?? 'Error accepting order',
          type: SnackbarType.error,
        );
      }
    }
  }

  Future<void> _openChatWithCustomer(OrderModel order) async {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;

    final chatRepo = ref.read(chatRepositoryProvider);
    final result = await chatRepo.createOrGetThreadWithContext(
      currentUserId: user.uid,
      currentUserName: user.displayName ?? 'Rider',
      currentUserRole: 'rider',
      otherUserId: order.customerId,
      otherUserName: order.customerSnapshot['name']?.toString() ?? 'Customer',
      otherUserRole: 'customer',
      otherUserPhone: order.customerSnapshot['phone']?.toString() ?? '',
      contextType: 'order_delivery',
      contextId: order.id,
      contextMetadata: {
        'orderId': order.id,
        'orderNumber': order.orderNumber,
        'status': order.status.name,
        'total': order.totalAmount,
      },
    );

    if (result.isSuccess && mounted) {
      context.push('/chat/${result.value}');
    } else if (mounted) {
      ChawaSnackbar.show(
        context,
        message: 'Could not open chat: ${result.error}',
        type: SnackbarType.error,
      );
    }
  }

  Future<void> _openChatWithShop(OrderModel order) async {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;

    final sellerUid = order.sellerId.isNotEmpty
        ? order.sellerId
        : (order.shopSnapshot['ownerUid']?.toString() ??
           order.shopSnapshot['sellerUid']?.toString() ??
           order.shopId);

    if (user.uid == sellerUid) {
      ChawaSnackbar.show(context, message: 'You own this shop!');
      return;
    }

    final chatRepo = ref.read(chatRepositoryProvider);
    final result = await chatRepo.createOrGetThreadWithContext(
      currentUserId: user.uid,
      currentUserName: user.displayName ?? 'Rider',
      currentUserRole: 'rider',
      otherUserId: sellerUid,
      otherUserName: order.shopSnapshot['name']?.toString() ?? 'Shop',
      otherUserRole: 'seller',
      otherUserPhone: order.shopSnapshot['phone']?.toString() ?? '',
      contextType: 'order_delivery',
      contextId: order.id,
      contextMetadata: {
        'orderId': order.id,
        'orderNumber': order.orderNumber,
        'status': order.status.name,
        'total': order.totalAmount,
      },
    );

    if (result.isSuccess && mounted) {
      context.push('/chat/${result.value}');
    } else if (mounted) {
      ChawaSnackbar.show(
        context,
        message: 'Could not open chat: ${result.error}',
        type: SnackbarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderState = ref.watch(deliveryDetailsProvider(widget.orderId));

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
                    context.go(RoutePaths.riderDashboard);
                  }
                },
              ),
              title: Text(
                'Delivery Details',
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
        child: orderState.when(
          data: (order) {
            final shopName = order.shopSnapshot['name'] ?? 'Shop';
            final shopPhone = order.shopSnapshot['phone'] ?? '';
            final customerName = order.customerSnapshot['name'] ?? 'Customer';
            final customerPhone = order.customerSnapshot['phone'] ?? '';
            final deliveryAddress =
                order.deliveryAddress['street'] ??
                order.deliveryAddress['area'] ??
                'No address provided';

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Earnings Highlight Hero Card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFF34C759).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFF34C759).withValues(alpha: 0.35),
                            width: 0.5,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ESTIMATED EARNINGS',
                                  style: TextStyle(
                                    color: const Color(0xFF34C759),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Rider Delivery Payout',
                                  style: TextStyle(
                                    color: context.colors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '৳${(order.riderEarning > 0 ? order.riderEarning : (order.deliveryFee > 0 ? order.deliveryFee * 0.8 : 48)).toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                color: Color(0xFF34C759),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Route Details Card
                      Container(
                        padding: const EdgeInsets.all(16),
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
                            Text(
                              'ROUTE DETAILS',
                              style: TextStyle(
                                color: context.colors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Pickup Shop
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.store_rounded,
                                    color: AppColors.primary,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'PICKUP LOCATION',
                                        style: TextStyle(
                                          color: context.colors.textSecondary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        shopName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          letterSpacing: -0.2,
                                          color: context.colors.textPrimary,
                                        ),
                                      ),
                                      if (shopPhone.toString().isNotEmpty)
                                        Text(
                                          shopPhone,
                                          style: TextStyle(
                                            color: context.colors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      const SizedBox(height: 8),
                                      SizedBox(
                                        height: 32,
                                        child: OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(horizontal: 10),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            side: BorderSide(
                                              color: context.colors.border.withValues(alpha: 0.6),
                                              width: 0.8,
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.chat_bubble_rounded,
                                            size: 13,
                                            color: AppColors.primary,
                                          ),
                                          label: const Text(
                                            'Chat with Shop',
                                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                          ),
                                          onPressed: () => _openChatWithShop(order),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 15, top: 6, bottom: 6),
                              child: Container(
                                width: 1.5,
                                height: 24,
                                color: context.colors.border.withValues(alpha: 0.5),
                              ),
                            ),

                            // Delivery Destination
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF9500).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.location_on_rounded,
                                    color: Color(0xFFFF9500),
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'DELIVER TO CUSTOMER',
                                        style: TextStyle(
                                          color: context.colors.textSecondary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        customerName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          letterSpacing: -0.2,
                                          color: context.colors.textPrimary,
                                        ),
                                      ),
                                      if (customerPhone.toString().isNotEmpty)
                                        Text(
                                          customerPhone,
                                          style: TextStyle(
                                            color: context.colors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      const SizedBox(height: 3),
                                      Text(
                                        deliveryAddress,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: context.colors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          SizedBox(
                                            height: 32,
                                            child: OutlinedButton.icon(
                                              style: OutlinedButton.styleFrom(
                                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                side: BorderSide(
                                                  color: context.colors.border.withValues(alpha: 0.6),
                                                  width: 0.8,
                                                ),
                                              ),
                                              icon: const Icon(
                                                Icons.chat_bubble_rounded,
                                                size: 13,
                                                color: AppColors.primary,
                                              ),
                                              label: const Text(
                                                'Chat',
                                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                              ),
                                              onPressed: () => _openChatWithCustomer(order),
                                            ),
                                          ),
                                          if (customerPhone.toString().isNotEmpty) ...[
                                            const SizedBox(width: 8),
                                            SizedBox(
                                              height: 32,
                                              child: OutlinedButton.icon(
                                                style: OutlinedButton.styleFrom(
                                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  side: BorderSide(
                                                    color: context.colors.border.withValues(alpha: 0.6),
                                                    width: 0.8,
                                                  ),
                                                ),
                                                icon: const Icon(
                                                  Icons.phone_rounded,
                                                  size: 13,
                                                  color: Color(0xFF34C759),
                                                ),
                                                label: const Text(
                                                  'Call',
                                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                                ),
                                                onPressed: () => launchUrl(Uri.parse('tel:$customerPhone')),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Package Details Card
                      Container(
                        padding: const EdgeInsets.all(16),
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
                            Text(
                              'PACKAGE DETAILS',
                              style: TextStyle(
                                color: context.colors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Total Items',
                                  style: TextStyle(
                                    color: context.colors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  '${order.items.length} item(s)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Order Value',
                                  style: TextStyle(
                                    color: context.colors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  '৳${order.totalAmount.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Payment Type',
                                  style: TextStyle(
                                    color: context.colors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: order.paymentMethod == PaymentMethod.cod
                                        ? const Color(0xFFFF9500).withValues(alpha: 0.12)
                                        : const Color(0xFF34C759).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    order.paymentMethod.displayName,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                      color: order.paymentMethod == PaymentMethod.cod
                                          ? const Color(0xFFFF9500)
                                          : const Color(0xFF34C759),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Accept / Back Buttons
                      if (_isAccepting)
                        const Center(
                          child: CupertinoActivityIndicator(radius: 14),
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 50,
                                child: OutlinedButton(
                                  onPressed: () => Navigator.pop(context),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: context.colors.textPrimary,
                                    side: BorderSide(
                                      color: context.colors.border.withValues(alpha: 0.6),
                                      width: 0.8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: const Text(
                                    'Back',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: SizedBox(
                                height: 50,
                                child: ElevatedButton.icon(
                                  onPressed: () => _acceptOrder(order),
                                  icon: const Icon(Icons.check_circle_rounded, size: 20),
                                  label: const Text(
                                    'Accept Delivery',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF34C759),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            );
          },
          loading: () => const Center(
            child: CupertinoActivityIndicator(radius: 14),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                'Error loading order details: $err',
                style: const TextStyle(color: AppColors.destructive),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
