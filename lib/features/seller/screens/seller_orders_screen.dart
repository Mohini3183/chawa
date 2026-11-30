import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../data/models/order_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../data/repositories/chat_repository.dart';
import '../providers/seller_management_providers.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// S14/S16: Seller Orders Screen (Apple HIG Polished)
/// Tabs: New Orders, Processing, History
class SellerOrdersScreen extends ConsumerStatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  ConsumerState<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends ConsumerState<SellerOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<OrderModel> _newOrders = [];
  List<OrderModel> _processingOrders = [];
  List<OrderModel> _historyOrders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadOrders();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() async {
    setState(() => _isLoading = true);
    final sellerId = ref.read(authRepositoryProvider).currentUser?.uid ??
        await ref.read(currentShopIdProvider.future);
    if (sellerId == null) return;
    final orderRepo = ref.read(orderRepositoryProvider);

    final newResult = await orderRepo.getSellerNewOrders(sellerId);
    final procResult = await orderRepo.getSellerProcessingOrders(sellerId);
    final histResult = await orderRepo.getSellerOrderHistory(sellerId);

    if (mounted) {
      setState(() {
        _newOrders = newResult.isSuccess ? newResult.value!.data : [];
        _processingOrders = procResult.isSuccess ? procResult.value!.data : [];
        _historyOrders = histResult.isSuccess ? histResult.value!.data : [];
        _isLoading = false;
      });
    }
  }

  Future<void> _openChatWithCustomer(OrderModel order) async {
    HapticFeedback.lightImpact();
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;

    final chatRepo = ref.read(chatRepositoryProvider);
    final result = await chatRepo.createOrGetThreadWithContext(
      currentUserId: user.uid,
      currentUserName: order.shopSnapshot['name']?.toString() ?? 'Seller',
      currentUserRole: 'seller',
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
      );
    }
  }

  Future<void> _openChatWithRider(OrderModel order) async {
    HapticFeedback.lightImpact();
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null || order.riderId == null) return;

    if (user.uid == order.riderId) {
      ChawaSnackbar.show(
        context,
        message: 'You are the assigned rider for this order.',
      );
      return;
    }

    final chatRepo = ref.read(chatRepositoryProvider);
    final result = await chatRepo.createOrGetThreadWithContext(
      currentUserId: user.uid,
      currentUserName: order.shopSnapshot['name']?.toString() ?? 'Seller',
      currentUserRole: 'seller',
      otherUserId: order.riderId!,
      otherUserName: order.riderSnapshot['name']?.toString() ?? 'Rider',
      otherUserRole: 'rider',
      otherUserPhone: order.riderSnapshot['phone']?.toString() ?? '',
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
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight + 48),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                color: context.colors.background.withValues(alpha: 0.85),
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
                centerTitle: true,
                title: Text(
                  'Orders',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    letterSpacing: -0.4,
                    color: context.colors.textPrimary,
                  ),
                ),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(48),
                  child: Container(
                    height: 40,
                    margin: const EdgeInsets.only(
                      left: 16,
                      right: 16,
                      bottom: 8,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      labelColor: Colors.white,
                      unselectedLabelColor: context.colors.textSecondary,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      indicator: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        letterSpacing: -0.2,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                      onTap: (_) => HapticFeedback.selectionClick(),
                      tabs: [
                        Tab(text: 'New (${_newOrders.length})'),
                        Tab(text: 'Processing (${_processingOrders.length})'),
                        Tab(text: 'History (${_historyOrders.length})'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: _isLoading
              ? const Center(child: CupertinoActivityIndicator(radius: 14))
              : RefreshIndicator(
                  onRefresh: _loadOrders,
                  color: AppColors.primary,
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildOrderList(_newOrders, isNew: true),
                      _buildOrderList(_processingOrders, isProcessing: true),
                      _buildOrderList(_historyOrders),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildOrderList(
    List<OrderModel> orders, {
    bool isNew = false,
    bool isProcessing = false,
  }) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: context.colors.surfaceVariant,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(
                isNew
                    ? Icons.receipt_long_rounded
                    : isProcessing
                        ? Icons.local_shipping_rounded
                        : Icons.history_rounded,
                size: 38,
                color: context.colors.textTertiary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isNew
                  ? 'No new orders'
                  : isProcessing
                      ? 'No orders being processed'
                      : 'No order history yet',
              style: TextStyle(
                color: context.colors.textSecondary,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.only(
        top: AppSpacing.md,
        bottom: MediaQuery.paddingOf(context).bottom + 88,
        left: AppSpacing.lg,
        right: AppSpacing.lg,
      ),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        return _buildOrderCard(order, isNew: isNew, isProcessing: isProcessing);
      },
    );
  }

  Widget _buildOrderCard(
    OrderModel order, {
    bool isNew = false,
    bool isProcessing = false,
  }) {
    final dateStr = DateFormat('dd MMM, hh:mm a').format(order.createdAt);
    final customerName =
        (order.customerSnapshot['name'] as String?) ?? 'Customer';
    final statusColor = _getStatusColor(order.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isNew
              ? AppColors.primary.withValues(alpha: 0.6)
              : context.colors.border.withValues(alpha: 0.6),
          width: isNew ? 1.5 : 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '#${(order.id.length > 8 ? order.id.substring(0, 8) : order.id).toUpperCase()}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    fontFamily: 'monospace',
                    color: context.colors.textPrimary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    order.status.displayName,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Customer & date
            Row(
              children: [
                Icon(
                  Icons.person_rounded,
                  size: 16,
                  color: context.colors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    customerName,
                    style: TextStyle(
                      color: context.colors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.chat_bubble_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  tooltip: 'Message Customer',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => _openChatWithCustomer(order),
                ),
                if (order.customerSnapshot['phone'] != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(
                      Icons.chat_rounded,
                      size: 16,
                      color: Color(0xFF25D366),
                    ),
                    tooltip: 'WhatsApp Customer',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      final raw = order.customerSnapshot['phone']
                              ?.toString()
                              .replaceAll(RegExp(r'\D'), '') ??
                          '';
                      final waPhone = raw.startsWith('880')
                          ? raw
                          : (raw.startsWith('0') ? '88$raw' : '880$raw');
                      launchUrl(
                        Uri.parse(
                          'https://wa.me/$waPhone?text=${Uri.encodeComponent('Hello ${order.customerSnapshot['name'] ?? ''}, regarding your order #${order.orderNumber} from our shop on Chawa: ')}',
                        ),
                        mode: LaunchMode.externalApplication,
                      );
                    },
                  ),
                ],
                if (order.riderId != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(
                      Icons.two_wheeler_rounded,
                      size: 18,
                      color: Color(0xFF007AFF),
                    ),
                    tooltip: 'Message Rider',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _openChatWithRider(order),
                  ),
                ],
                const SizedBox(width: 10),
                Text(
                  dateStr,
                  style: TextStyle(
                    color: context.colors.textTertiary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Items summary
            Text(
              '${order.items.length} item${order.items.length > 1 ? 's' : ''} · ${order.paymentMethod.displayName}',
              style: TextStyle(
                color: context.colors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 6),

            // Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total: ৳${order.totalAmount.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    letterSpacing: -0.3,
                    color: context.colors.textPrimary,
                  ),
                ),
                if (order.paymentMethod == PaymentMethod.cod)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'COD',
                      style: TextStyle(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),

            // Action buttons
            if (isNew) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Divider(
                  height: 1,
                  thickness: 0.5,
                  color: context.colors.divider.withValues(alpha: 0.5),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () => _showRejectDialog(order),
                        icon: const Icon(Icons.close_rounded, size: 18),
                        label: const Text(
                          'Reject',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.destructive,
                          side: BorderSide(
                            color: AppColors.destructive.withValues(alpha: 0.6),
                            width: 0.5,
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
                      child: FilledButton.icon(
                        onPressed: () => _acceptOrder(order),
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text(
                          'Accept',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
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
            ] else if (isProcessing) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Divider(
                  height: 1,
                  thickness: 0.5,
                  color: context.colors.divider.withValues(alpha: 0.5),
                ),
              ),
              _buildProcessingAction(order),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProcessingAction(OrderModel order) {
    switch (order.status) {
      case OrderStatus.accepted:
        return SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            onPressed: () => _updateStatus(order, OrderStatus.packed),
            icon: const Icon(Icons.inventory_2_rounded, size: 18),
            label: const Text(
              'Mark as Packed',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        );
      case OrderStatus.packed:
        return SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            onPressed: () => _updateStatus(order, OrderStatus.readyForPickup),
            icon: const Icon(Icons.local_shipping_rounded, size: 18),
            label: const Text(
              'Ready for Pickup',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.statusReady,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        );
      default:
        return Text(
          'Waiting: ${order.status.displayName}',
          style: TextStyle(
            color: context.colors.textSecondary,
            fontStyle: FontStyle.italic,
            fontSize: 13,
          ),
        );
    }
  }

  Future<void> _acceptOrder(OrderModel order) async {
    HapticFeedback.mediumImpact();
    final result = await ref
        .read(orderRepositoryProvider)
        .updateOrderStatus(order.id, OrderStatus.accepted);
    if (result.isSuccess) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Order accepted!',
          type: SnackbarType.success,
        );
      }
      _loadOrders();
    } else {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: result.error ?? 'Failed',
          type: SnackbarType.error,
        );
      }
    }
  }

  Future<void> _updateStatus(OrderModel order, OrderStatus newStatus) async {
    HapticFeedback.mediumImpact();
    final result = await ref
        .read(orderRepositoryProvider)
        .updateOrderStatus(order.id, newStatus);
    if (result.isSuccess) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Order updated to ${newStatus.displayName}',
          type: SnackbarType.success,
        );
      }
      _loadOrders();
    } else {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: result.error ?? 'Failed',
          type: SnackbarType.error,
        );
      }
    }
  }

  void _showRejectDialog(OrderModel order) {
    HapticFeedback.lightImpact();
    final reasonController = TextEditingController();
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
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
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
              const SizedBox(height: 18),
              Text(
                'Reject Order',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  letterSpacing: -0.3,
                  color: context.colors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: context.colors.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: context.colors.border.withValues(alpha: 0.6),
                    width: 0.5,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: TextField(
                  controller: reasonController,
                  maxLines: 3,
                  style: TextStyle(color: context.colors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Reason for rejection (e.g. Out of stock)...',
                    hintStyle: TextStyle(
                      color: context.colors.textTertiary,
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.destructive,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () async {
                    if (reasonController.text.trim().isEmpty) {
                      ChawaSnackbar.show(
                        context,
                        message: 'Please provide a reason',
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    final result = await ref
                        .read(orderRepositoryProvider)
                        .rejectOrder(order.id, reasonController.text.trim());
                    if (result.isSuccess) {
                      if (mounted) {
                        ChawaSnackbar.show(
                          context,
                          message: 'Order rejected and stock restored',
                          type: SnackbarType.error,
                        );
                      }
                      _loadOrders();
                    } else {
                      if (mounted) {
                        ChawaSnackbar.show(
                          context,
                          message: result.error ?? 'Failed',
                          type: SnackbarType.error,
                        );
                      }
                    }
                  },
                  child: const Text(
                    'Reject Order',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    side: BorderSide(
                      color: context.colors.border.withValues(alpha: 0.6),
                      width: 0.5,
                    ),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.placed:
        return AppColors.statusPlaced;
      case OrderStatus.accepted:
        return AppColors.statusAccepted;
      case OrderStatus.packed:
        return AppColors.statusPacked;
      case OrderStatus.readyForPickup:
        return AppColors.statusReady;
      case OrderStatus.riderAssigned:
        return AppColors.statusPickedUp;
      case OrderStatus.pickedUp:
        return AppColors.statusPickedUp;
      case OrderStatus.outForDelivery:
        return AppColors.statusPickedUp;
      case OrderStatus.delivered:
        return AppColors.statusDelivered;
      case OrderStatus.completed:
        return AppColors.statusDelivered;
      case OrderStatus.rejected:
        return AppColors.statusRejected;
      case OrderStatus.adminCancelled:
        return AppColors.statusCancelled;
      case OrderStatus.cancelled:
        return AppColors.statusCancelled;
    }
  }
}
