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
import '../../../data/repositories/rider_repository.dart';
import '../../../data/repositories/chat_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:chawa/app/theme/chawa_colors.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/widgets/chawa_confetti.dart';

final riderActiveOrderProvider = FutureProvider.autoDispose<OrderModel?>((
  ref,
) async {
  final user = ref.watch(authRepositoryProvider).currentUser;
  if (user == null) return null;
  final repo = ref.watch(riderRepositoryProvider);
  final result = await repo.getRiderActiveOrder(user.uid);
  return result.value;
});

/// C35/R5/R6/R7: Active Delivery Screen (Polished to Apple HIG)
/// Manages ongoing delivery lifecycle (Assigned -> PickedUp -> OutForDelivery -> Delivered).
class ActiveDeliveryScreen extends ConsumerStatefulWidget {
  const ActiveDeliveryScreen({super.key});

  @override
  ConsumerState<ActiveDeliveryScreen> createState() =>
      _ActiveDeliveryScreenState();
}

class _ActiveDeliveryScreenState extends ConsumerState<ActiveDeliveryScreen> {
  bool _isProcessing = false;

  Future<void> _updateStatus(OrderModel order, OrderStatus nextStatus) async {
    setState(() => _isProcessing = true);
    final repo = ref.read(orderRepositoryProvider);
    final result = await repo.updateOrderStatus(order.id, nextStatus);

    if (mounted) {
      setState(() => _isProcessing = false);
      if (result.isSuccess) {
        SoundService.playOrderSuccess(ref);
        ChawaConfetti.burst(context);
        ChawaSnackbar.show(
          context,
          message: 'Status updated to ${nextStatus.displayName}',
          type: SnackbarType.success,
        );
        ref.invalidate(riderActiveOrderProvider);
      } else {
        ChawaSnackbar.show(
          context,
          message: result.error ?? 'Failed to update status',
          type: SnackbarType.error,
        );
      }
    }
  }

  Future<void> _showCompleteDeliveryDialog(OrderModel order) async {
    final isPrepaid = order.paymentMethod != PaymentMethod.cod &&
        (order.paymentStatus == PaymentStatus.paid ||
            order.paymentStatus == PaymentStatus.mockPaid);
    final isCod = !isPrepaid;
    bool cashConfirmed = !isCod;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 14,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // iOS Sheet Handle
                  Center(
                    child: Container(
                      width: 36,
                      height: 5,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: context.colors.border,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  Text(
                    'Complete Delivery',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      letterSpacing: -0.4,
                      color: context.colors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),

                  if (isCod) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF9500).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFFF9500).withValues(alpha: 0.35),
                          width: 0.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.payments_rounded,
                                color: Color(0xFFFF9500),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Cash on Delivery (COD)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFFF9500),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Please collect exactly ৳${order.totalAmount.toStringAsFixed(0)} in cash from customer before handing over the parcel.',
                            style: TextStyle(
                              fontSize: 13,
                              color: context.colors.textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: () => setModalState(() => cashConfirmed = !cashConfirmed),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Icon(
                              cashConfirmed
                                  ? Icons.check_box_rounded
                                  : Icons.check_box_outline_blank_rounded,
                              color: cashConfirmed
                                  ? const Color(0xFF34C759)
                                  : context.colors.textSecondary,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'I confirm I have received ৳${order.totalAmount.toStringAsFixed(0)} in full cash from the customer.',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF34C759).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF34C759).withValues(alpha: 0.35),
                          width: 0.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xFF34C759),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Prepaid order. No cash collection required. Hand over parcel to customer.',
                              style: TextStyle(
                                fontSize: 13,
                                color: context.colors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: cashConfirmed
                          ? () {
                              Navigator.pop(ctx);
                              _completeDelivery(order, cashConfirmed);
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF34C759),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Mark Delivered',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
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
                      child: const Text('Cancel'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _completeDelivery(OrderModel order, bool cashConfirmed) async {
    setState(() => _isProcessing = true);
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;

    final riderRepo = ref.read(riderRepositoryProvider);
    final result = await riderRepo.completeDeliveryWithPaymentConfirmation(
      orderId: order.id,
      riderId: user.uid,
      isCod: order.paymentMethod == PaymentMethod.cod,
      paymentConfirmed: cashConfirmed,
    );

    if (mounted) {
      setState(() => _isProcessing = false);
      if (result.isSuccess) {
        SoundService.playOrderSuccess(ref);
        ChawaConfetti.burst(context);
        ChawaSnackbar.show(
          context,
          message: 'Delivery Completed Successfully! 🎉',
          type: SnackbarType.success,
        );
        ref.invalidate(riderActiveOrderProvider);
        context.go(RoutePaths.riderDashboard);
      } else {
        ChawaSnackbar.show(
          context,
          message: result.error ?? 'Failed to complete delivery',
          type: SnackbarType.error,
        );
      }
    }
  }

  Future<void> _openChatWithCustomer(
    BuildContext context,
    WidgetRef ref,
    OrderModel order,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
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

    if (result.isSuccess && context.mounted) {
      context.push('/chat/${result.value}');
    } else if (context.mounted) {
      ChawaSnackbar.show(
        context,
        message: 'Could not open chat: ${result.error}',
        type: SnackbarType.error,
      );
    }
  }

  Future<void> _openChatWithShop(
    BuildContext context,
    WidgetRef ref,
    OrderModel order,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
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

    if (result.isSuccess && context.mounted) {
      context.push('/chat/${result.value}');
    } else if (context.mounted) {
      ChawaSnackbar.show(
        context,
        message: 'Could not open chat: ${result.error}',
        type: SnackbarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeOrderState = ref.watch(riderActiveOrderProvider);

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
                'Active Delivery',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                  color: context.colors.textPrimary,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: 'Refresh Status',
                  icon: const Icon(Icons.refresh_rounded, size: 22),
                  onPressed: () => ref.invalidate(riderActiveOrderProvider),
                ),
                const SizedBox(width: 4),
              ],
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
        child: activeOrderState.when(
          data: (order) {
            if (order == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: const Color(0xFF34C759).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Icon(
                          Icons.check_circle_rounded,
                          size: 38,
                          color: Color(0xFF34C759),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'No Active Delivery',
                        style: TextStyle(
                          color: context.colors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'You are not currently delivering an order.\nCheck the available queue to accept new tasks.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: context.colors.textSecondary,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              context.go(RoutePaths.riderAvailableOrders),
                          icon: const Icon(Icons.search_rounded, size: 18),
                          label: const Text(
                            'Find Orders to Deliver',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final isAssigned = order.status == OrderStatus.riderAssigned;
            final isPickedUp = order.status == OrderStatus.pickedUp;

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
                      // Header Lifecycle Progress Card
                      Container(
                        padding: const EdgeInsets.all(18),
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
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Order #${(order.id.length > 8 ? order.id.substring(0, 8) : order.id).toUpperCase()}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 17,
                                    letterSpacing: -0.4,
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    order.status.displayName,
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildStepIndicator('Assigned', true),
                                _buildStepLine(
                                  isPickedUp ||
                                      order.status == OrderStatus.outForDelivery,
                                ),
                                _buildStepIndicator(
                                  'Picked Up',
                                  isPickedUp ||
                                      order.status == OrderStatus.outForDelivery,
                                ),
                                _buildStepLine(
                                  order.status == OrderStatus.outForDelivery,
                                ),
                                _buildStepIndicator(
                                  'On the Way',
                                  order.status == OrderStatus.outForDelivery,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Pickup Shop Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isAssigned
                                ? const Color(0xFFFF9500).withValues(alpha: 0.5)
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
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.store_rounded,
                                    color: AppColors.primary,
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'PICKUP FROM SHOP',
                                  style: TextStyle(
                                    color: context.colors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const Spacer(),
                                if (isAssigned)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFF9500).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Current Stop',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFFF9500),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              order.shopSnapshot['name']?.toString() ?? 'Shop',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                letterSpacing: -0.2,
                                color: context.colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              order.shopSnapshot['shortAddress']?.toString() ??
                                  order.shopSnapshot['address']?.toString() ??
                                  'Shop address not specified',
                              style: TextStyle(
                                color: context.colors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 40,
                                    child: OutlinedButton.icon(
                                      onPressed: () => _openChatWithShop(context, ref, order),
                                      icon: const Icon(
                                        Icons.chat_bubble_rounded,
                                        size: 15,
                                        color: AppColors.primary,
                                      ),
                                      label: const Text(
                                        'Chat Shop',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        side: BorderSide(
                                          color: context.colors.border.withValues(alpha: 0.6),
                                          width: 0.8,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (order.shopSnapshot['phone'] != null &&
                                    order.shopSnapshot['phone'].toString().isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: SizedBox(
                                      height: 40,
                                      child: OutlinedButton.icon(
                                        onPressed: () => launchUrl(
                                          Uri.parse('tel:${order.shopSnapshot['phone']}'),
                                        ),
                                        icon: const Icon(
                                          Icons.phone_rounded,
                                          size: 15,
                                          color: Color(0xFF34C759),
                                        ),
                                        label: const Text(
                                          'Call Shop',
                                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          side: BorderSide(
                                            color: context.colors.border.withValues(alpha: 0.6),
                                            width: 0.8,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SizedBox(
                                    height: 40,
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        final addr = order.shopSnapshot['shortAddress'] ??
                                            order.shopSnapshot['address'] ??
                                            order.shopSnapshot['name'] ??
                                            '';
                                        final uri = Uri.parse(
                                          'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(addr.toString())}',
                                        );
                                        launchUrl(uri, mode: LaunchMode.externalApplication);
                                      },
                                      icon: const Icon(
                                        Icons.navigation_rounded,
                                        size: 15,
                                        color: Colors.white,
                                      ),
                                      label: const Text(
                                        'GPS',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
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
                      const SizedBox(height: 16),

                      // Customer Info Destination Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: !isAssigned
                                ? const Color(0xFFFF9500).withValues(alpha: 0.5)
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
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF9500).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.location_on_rounded,
                                    color: Color(0xFFFF9500),
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'DELIVERY DESTINATION',
                                  style: TextStyle(
                                    color: context.colors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const Spacer(),
                                if (!isAssigned)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFF9500).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Current Stop',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFFF9500),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        order.customerSnapshot['name'] ?? 'Customer',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                          letterSpacing: -0.2,
                                          color: context.colors.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        order.customerSnapshot['phone'] ?? 'No Phone',
                                        style: TextStyle(
                                          color: context.colors.textSecondary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.chat_bubble_rounded,
                                      color: AppColors.primary,
                                      size: 16,
                                    ),
                                  ),
                                  tooltip: 'Chat with Customer',
                                  onPressed: () => _openChatWithCustomer(context, ref, order),
                                ),
                                if (order.customerSnapshot['phone'] != null) ...[
                                  IconButton(
                                    icon: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF34C759).withValues(alpha: 0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.phone_rounded,
                                        color: Color(0xFF34C759),
                                        size: 16,
                                      ),
                                    ),
                                    tooltip: 'Call Customer',
                                    onPressed: () => launchUrl(
                                      Uri.parse('tel:${order.customerSnapshot['phone']}'),
                                    ),
                                  ),
                                  IconButton(
                                    icon: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF25D366).withValues(alpha: 0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.chat_rounded,
                                        color: Color(0xFF25D366),
                                        size: 16,
                                      ),
                                    ),
                                    tooltip: 'WhatsApp Customer',
                                    onPressed: () {
                                      final rawPhone = order.customerSnapshot['phone']
                                              ?.toString()
                                              .replaceAll(RegExp(r'\D'), '') ??
                                          '';
                                      final waPhone = rawPhone.startsWith('880')
                                          ? rawPhone
                                          : (rawPhone.startsWith('0')
                                              ? '88$rawPhone'
                                              : '880$rawPhone');
                                      launchUrl(
                                        Uri.parse(
                                          'https://wa.me/$waPhone?text=${Uri.encodeComponent('Hello! This is your Chawa delivery rider regarding order #${order.orderNumber}.')}',
                                        ),
                                        mode: LaunchMode.externalApplication,
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 10),
                            Divider(
                              height: 0.5,
                              thickness: 0.5,
                              color: context.colors.border.withValues(alpha: 0.4),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              order.deliveryAddress['street'] ??
                                  order.deliveryAddress['area'] ??
                                  'Address not specified',
                              style: TextStyle(
                                fontSize: 13,
                                color: context.colors.textPrimary,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              height: 44,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  final address = order.deliveryAddress['street'] ??
                                      order.deliveryAddress['area'] ??
                                      'Bangladesh';
                                  final uri = Uri.parse(
                                    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address.toString())}',
                                  );
                                  launchUrl(uri, mode: LaunchMode.externalApplication);
                                },
                                icon: const Icon(Icons.navigation_rounded, size: 16),
                                label: const Text(
                                  'GPS Route to Customer',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF007AFF),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Order Summary Card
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
                              'ORDER SUMMARY',
                              style: TextStyle(
                                color: context.colors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...order.items.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${item.quantity}x ${item.name}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '৳${(item.finalPrice * item.quantity).toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Divider(
                              height: 0.5,
                              thickness: 0.5,
                              color: context.colors.border.withValues(alpha: 0.4),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Total Order Value',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '৳${order.totalAmount.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                    letterSpacing: -0.3,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Payment Method',
                                  style: TextStyle(
                                    color: context.colors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: order.paymentMethod == PaymentMethod.cod
                                        ? const Color(0xFFFF9500).withValues(alpha: 0.12)
                                        : const Color(0xFF34C759).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    order.paymentMethod.displayName,
                                    style: TextStyle(
                                      color: order.paymentMethod == PaymentMethod.cod
                                          ? const Color(0xFFFF9500)
                                          : const Color(0xFF34C759),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Lifecycle Transition Action Buttons
                      if (_isProcessing)
                        const Center(
                          child: CupertinoActivityIndicator(radius: 14),
                        )
                      else if (isAssigned)
                        SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: () => _updateStatus(order, OrderStatus.pickedUp),
                            icon: const Icon(Icons.shopping_bag_rounded, size: 20),
                            label: const Text(
                              'Confirm Pickup from Shop',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        )
                      else if (isPickedUp) ...[
                        SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: () =>
                                _updateStatus(order, OrderStatus.outForDelivery),
                            icon: const Icon(Icons.directions_bike_rounded, size: 20),
                            label: const Text(
                              'Start Delivery to Customer',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF007AFF),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: () => _showCompleteDeliveryDialog(order),
                            icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                            label: const Text(
                              'Already at Customer? Complete Now',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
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
                          ),
                        ),
                      ] else
                        SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: () => _showCompleteDeliveryDialog(order),
                            icon: const Icon(Icons.check_circle_rounded, size: 20),
                            label: const Text(
                              'Complete Delivery & Collect Payment',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 40,
                    color: AppColors.destructive,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Error: $err',
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textSecondary,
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

  Widget _buildStepIndicator(String label, bool active) {
    return Column(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: active ? AppColors.primary : context.colors.surfaceVariant,
            shape: BoxShape.circle,
          ),
          child: Icon(
            active ? Icons.check_rounded : Icons.circle,
            size: 14,
            color: active ? Colors.white : context.colors.textSecondary.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: active ? context.colors.textPrimary : context.colors.textSecondary,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildStepLine(bool active) {
    return Expanded(
      child: Container(
        height: 2,
        color: active ? AppColors.primary : context.colors.border.withValues(alpha: 0.5),
        margin: const EdgeInsets.only(bottom: 20),
      ),
    );
  }
}
