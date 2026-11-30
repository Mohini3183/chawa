import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/enums/order_status.dart';
import '../../../data/models/enums/payment_enums.dart';
import '../../../data/repositories/order_repository.dart';

/// A8: Admin Platform Order Oversight Screen
class AdminOrdersScreen extends ConsumerStatefulWidget {
  /// When set, auto-scrolls to and highlights the order with this ID.
  /// Used for deep-link from notifications and audit log entries.
  final String? initialOrderId;

  const AdminOrdersScreen({super.key, this.initialOrderId});

  @override
  ConsumerState<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends ConsumerState<AdminOrdersScreen> {
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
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
          'Platform Orders Oversight',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
            letterSpacing: -0.4,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: context.colors.border.withValues(alpha: 0.5),
                  width: 0.5,
                ),
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 8,
              ),
              child: Row(
                children: [
                  _buildFilterPill('All Orders', 'all'),
                  const SizedBox(width: 8),
                  _buildFilterPill('Active / Processing', 'active'),
                  const SizedBox(width: 8),
                  _buildFilterPill('Delivered / Completed', 'completed'),
                  const SizedBox(width: 8),
                  _buildFilterPill('Cancelled / Disputed', 'cancelled'),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('orders')
                  .limit(50)
                  .snapshots(),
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
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 48,
                            color: AppColors.error,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Error loading orders',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: context.colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${snapshot.error}',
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

                var docs = snapshot.data?.docs ?? [];
                if (_filter != 'all') {
                  docs = docs.where((doc) {
                    final status =
                        (doc.data() as Map<String, dynamic>)['status'] ?? '';
                    if (_filter == 'active') {
                      return status != 'completed' &&
                          status != 'delivered' &&
                          status != 'cancelled' &&
                          status != 'rejected' &&
                          status != 'adminCancelled';
                    }
                    if (_filter == 'completed') {
                      return status == 'completed' || status == 'delivered';
                    }
                    if (_filter == 'cancelled') {
                      return status == 'cancelled' ||
                          status == 'rejected' ||
                          status == 'adminCancelled';
                    }
                    return true;
                  }).toList();
                }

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
                            Icons.receipt_long_rounded,
                            size: 28,
                            color: context.colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'No orders found matching "$_filter".',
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
                    final status = data['status'] ?? 'placed';
                    final total = data['totalAmount'] ?? 0;
                    final customerId = data['customerId'] ?? 'Unknown';
                    final paymentMethod = data['paymentMethod'] ?? 'cod';
                    final paymentStatus = data['paymentStatus'] ?? 'unpaid';
                    final paymentDetails =
                        data['paymentDetails'] as Map<String, dynamic>? ?? {};

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: context.colors.border.withValues(alpha: 0.5),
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
                                'Order #${id.length > 8 ? id.substring(0, 8) : id}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  letterSpacing: -0.3,
                                  color: context.colors.textPrimary,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _getStatusColor(status)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  status.toString().toUpperCase(),
                                  style: TextStyle(
                                    color: _getStatusColor(status),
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
                            'Customer UID: $customerId',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Total Amount: ৳$total',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF34C759),
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                paymentMethod == 'mobileBanking'
                                    ? Icons.phone_android_rounded
                                    : Icons.payments_outlined,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Payment: ${paymentMethod.toString().toUpperCase()} (${paymentStatus.toString().toUpperCase()})',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: paymentStatus == 'paid'
                                      ? const Color(0xFF34C759)
                                      : (paymentStatus ==
                                                  'pendingVerification' ||
                                              paymentStatus == 'pending'
                                          ? Colors.orange.shade800
                                          : context.colors.textSecondary),
                                ),
                              ),
                            ],
                          ),
                          if (paymentMethod == 'mobileBanking' &&
                              paymentDetails.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: context.colors.surfaceVariant
                                    .withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: context.colors.border
                                      .withValues(alpha: 0.4),
                                  width: 0.5,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.verified_outlined,
                                        size: 14,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Mobile Banking Proof (${paymentDetails['provider'] ?? 'Unknown'}):',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Sender: ${paymentDetails['senderNumber'] ?? 'N/A'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: context.colors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    'TrxID: ${paymentDetails['transactionId'] ?? 'N/A'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: context.colors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  if (paymentStatus != 'paid')
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF34C759),
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                        onPressed: () {
                                          HapticFeedback.selectionClick();
                                          _verifyPayment(id);
                                        },
                                        icon: const Icon(
                                          Icons.verified_rounded,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'Verify & Mark Paid',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  _showOverrideModal(context, id, status);
                                },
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
                                icon: const Icon(
                                  Icons.admin_panel_settings_rounded,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Override Status',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (status != 'cancelled' &&
                                  status != 'completed')
                                ElevatedButton.icon(
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    _forceCancel(id);
                                  },
                                  icon: const Icon(
                                    Icons.cancel_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Force Cancel',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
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

  Widget _buildFilterPill(String label, String value) {
    final isSelected = _filter == value;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _filter = value);
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : context.colors.surfaceVariant.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? Colors.white : context.colors.textSecondary,
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
      case 'delivered':
        return const Color(0xFF34C759);
      case 'cancelled':
      case 'customerCancelled':
      case 'rejected':
      case 'sellerRejected':
      case 'adminCancelled':
        return AppColors.destructive;
      case 'shipped':
      case 'picked_up':
      case 'pickedUp':
      case 'out_for_delivery':
      case 'outForDelivery':
      case 'riderAssigned':
      case 'readyForPickup':
        return const Color(0xFF007AFF);
      default:
        return Colors.orange.shade800;
    }
  }

  void _showOverrideModal(
    BuildContext context,
    String orderId,
    String currentStatus,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Container(
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(top: 10, bottom: 12),
                      decoration: BoxDecoration(
                        color: context.colors.border.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      child: Text(
                        'Override Order Status',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: context.colors.textPrimary,
                        ),
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: 0.5,
                      color: context.colors.border.withValues(alpha: 0.5),
                    ),
                    for (final st in [
                      OrderStatus.placed.name,
                      OrderStatus.accepted.name,
                      OrderStatus.packed.name,
                      OrderStatus.readyForPickup.name,
                      OrderStatus.riderAssigned.name,
                      OrderStatus.pickedUp.name,
                      OrderStatus.outForDelivery.name,
                      OrderStatus.delivered.name,
                      OrderStatus.completed.name,
                      OrderStatus.adminCancelled.name,
                    ])
                      ListTile(
                        title: Text(
                          st.toUpperCase(),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: currentStatus == st
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: currentStatus == st
                                ? AppColors.primary
                                : context.colors.textPrimary,
                          ),
                        ),
                        trailing: currentStatus == st
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primary,
                                size: 20,
                              )
                            : null,
                        onTap: () async {
                          Navigator.pop(ctx);
                          if (st == OrderStatus.adminCancelled.name) {
                            _forceCancel(orderId);
                            return;
                          }
                          HapticFeedback.mediumImpact();
                          try {
                            final updateData = <String, dynamic>{
                              'status': st,
                              'updatedAt': FieldValue.serverTimestamp(),
                              'statusTimestamps.$st':
                                  FieldValue.serverTimestamp(),
                            };
                            await FirebaseFirestore.instance
                                .collection('orders')
                                .doc(orderId)
                                .update(updateData);
                            if (context.mounted) {
                              ChawaSnackbar.show(
                                context,
                                message: 'Order status overridden to $st.',
                                type: SnackbarType.success,
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ChawaSnackbar.show(
                                context,
                                message: 'Failed to update: $e',
                                type: SnackbarType.error,
                              );
                            }
                          }
                        },
                      ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _forceCancel(String orderId) {
    final reasonController = TextEditingController(
      text: 'Administrative override',
    );
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Force Cancel Order'),
        content: Padding(
          padding: const EdgeInsets.only(top: 10.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This will immediately terminate the order, restore inventory stock, and write an audit log. Continue?',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              CupertinoTextField(
                controller: reasonController,
                placeholder: 'Cancellation Reason',
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: CupertinoColors.extraLightBackgroundGray,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('No'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () async {
              final reason = reasonController.text.trim().isEmpty
                  ? 'Administrative override'
                  : reasonController.text.trim();
              Navigator.pop(ctx);
              HapticFeedback.mediumImpact();
              final res = await ref
                  .read(orderRepositoryProvider)
                  .adminCancelOrder(orderId, reason);
              if (mounted) {
                if (res.isSuccess) {
                  ChawaSnackbar.show(
                    context,
                    message: 'Order force cancelled & stock restored.',
                    type: SnackbarType.warning,
                  );
                } else {
                  ChawaSnackbar.show(
                    context,
                    message: res.error ?? 'Cancellation failed',
                    type: SnackbarType.error,
                  );
                }
              }
            },
            child: const Text('Yes, Cancel Order'),
          ),
        ],
      ),
    );
  }

  Future<void> _verifyPayment(String orderId) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Verify Mobile Payment'),
        content: const Padding(
          padding: EdgeInsets.only(top: 8.0),
          child: Text(
            'Confirm that you have checked the merchant account and verified the transaction ID? This will mark the order payment as PAID.',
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
            child: const Text('Confirm Verification'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    HapticFeedback.mediumImpact();
    final repo = ref.read(orderRepositoryProvider);
    final res = await repo.adminVerifyPayment(orderId, PaymentStatus.paid);
    if (res.isSuccess) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Payment verified and marked as PAID!',
          type: SnackbarType.success,
        );
      }
    } else {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Failed: ${res.error}',
          type: SnackbarType.error,
        );
      }
    }
  }
}
