import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/route_names.dart';
import '../../../data/models/order_model.dart';
import '../../../data/repositories/order_repository.dart';
import '../providers/cart_providers.dart';
import '../providers/order_providers.dart';
import '../../../core/widgets/app_image.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C18: Order History Screen with Apple HIG Tabs & Polish
class OrderHistoryScreen extends ConsumerWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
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
            'My Orders',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: context.colors.textPrimary,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded, size: 20),
              tooltip: 'Refresh Orders',
              onPressed: () {
                HapticFeedback.lightImpact();
                ref.invalidate(activeOrdersProvider);
                ref.invalidate(completedOrdersProvider);
                ref.invalidate(cancelledOrdersProvider);
              },
            ),
          ],
          bottom: TabBar(
            indicatorColor: AppColors.primary,
            indicatorWeight: 2.5,
            labelColor: AppColors.primary,
            unselectedLabelColor: context.colors.textSecondary,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            unselectedLabelStyle:
                const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
            tabs: const [
              Tab(text: 'Active'),
              Tab(text: 'Completed'),
              Tab(text: 'Cancelled'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OrdersTab(provider: activeOrdersProvider, isCompletedTab: false),
            _OrdersTab(provider: completedOrdersProvider, isCompletedTab: true),
            _OrdersTab(
              provider: cancelledOrdersProvider,
              isCompletedTab: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersTab extends ConsumerWidget {
  final AutoDisposeFutureProvider<List<OrderModel>> provider;
  final bool isCompletedTab;

  const _OrdersTab({required this.provider, required this.isCompletedTab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersState = ref.watch(provider);

    return ordersState.when(
      data: (orders) {
        if (orders.isEmpty) {
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async => ref.refresh(provider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.62,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xxl),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              color: context.colors.primarySurface,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: context.colors.border
                                    .withValues(alpha: 0.5),
                                width: 0.5,
                              ),
                            ),
                            child: Icon(
                              Icons.receipt_long_rounded,
                              size: 42,
                              color: context.colors.textTertiary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            isCompletedTab
                                ? 'No Completed Orders Yet'
                                : 'No Orders in this Category',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: context.colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Your orders will appear here once placed or updated.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: context.colors.textSecondary,
                              fontSize: 14,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => ref.refresh(provider.future),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: orders.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final order = orders[index];
                  final isCancelled = order.status == OrderStatus.cancelled ||
                      order.status == OrderStatus.rejected ||
                      order.status == OrderStatus.adminCancelled;
                  final statusColor = isCompletedTab
                      ? AppColors.statusDelivered
                      : isCancelled
                          ? AppColors.destructive
                          : AppColors.primary;

                  return Container(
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
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        onTap: () {
                          context.push(
                            RoutePaths.customerOrderTracking
                                .replaceAll(':id', order.id),
                          );
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Order #${order.id.length > 8 ? order.id.substring(0, 8) : order.id}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      letterSpacing: -0.2,
                                      color: context.colors.textPrimary,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      order.status.displayName.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.2,
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.storefront_rounded,
                                      size: 15,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      order.shopSnapshot['name'] ??
                                          'Verified Store',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                        color: context.colors.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${order.items.length} ${order.items.length == 1 ? 'item' : 'items'} • ৳${order.totalAmount.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: context.colors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Placed on: ${order.createdAt.day}/${order.createdAt.month}/${order.createdAt.year}',
                                style: TextStyle(
                                  color: context.colors.textTertiary,
                                  fontSize: 12,
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Divider(
                                  height: 1,
                                  thickness: 0.5,
                                  color: context.colors.divider,
                                ),
                              ),
                              if (isCompletedTab)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        HapticFeedback.lightImpact();
                                        context.push(
                                          RoutePaths.customerOrderTracking
                                              .replaceAll(':id', order.id),
                                        );
                                      },
                                      icon: const Icon(
                                        Icons.receipt_long_rounded,
                                        size: 15,
                                      ),
                                      label: const Text('Details'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            context.colors.textPrimary,
                                        side: BorderSide(
                                          color: context.colors.border
                                              .withValues(alpha: 0.6),
                                          width: 0.5,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _handleReview(context, order),
                                      icon: const Icon(
                                        Icons.star_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Review'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            context.colors.textPrimary,
                                        side: BorderSide(
                                          color: context.colors.border
                                              .withValues(alpha: 0.6),
                                          width: 0.5,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton.icon(
                                      onPressed: () =>
                                          _handleReorder(context, ref, order),
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      label: const Text(
                                        'Reorder',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                  ],
                                )
                              else if (isCancelled)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        HapticFeedback.lightImpact();
                                        context.push(
                                          RoutePaths.customerOrderTracking
                                              .replaceAll(':id', order.id),
                                        );
                                      },
                                      icon: const Icon(
                                        Icons.info_outline_rounded,
                                        size: 15,
                                      ),
                                      label: const Text('View Details'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            context.colors.textPrimary,
                                        side: BorderSide(
                                          color: context.colors.border
                                              .withValues(alpha: 0.6),
                                          width: 0.5,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton.icon(
                                      onPressed: () =>
                                          _handleReorder(context, ref, order),
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      label: const Text(
                                        'Reorder',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                  ],
                                )
                              else
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    if (order.status == OrderStatus.placed) ...[
                                      OutlinedButton.icon(
                                        onPressed: () => _handleCancelOrder(
                                          context,
                                          ref,
                                          order,
                                        ),
                                        icon: const Icon(
                                          Icons.cancel_outlined,
                                          size: 15,
                                          color: AppColors.destructive,
                                        ),
                                        label: const Text(
                                          'Cancel',
                                          style: TextStyle(
                                            color: AppColors.destructive,
                                          ),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          side: BorderSide(
                                            color: AppColors.destructive
                                                .withValues(alpha: 0.5),
                                            width: 0.8,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    FilledButton.icon(
                                      onPressed: () {
                                        HapticFeedback.lightImpact();
                                        context.push(
                                          RoutePaths.customerOrderTracking
                                              .replaceAll(':id', order.id),
                                        );
                                      },
                                      icon: const Icon(
                                        Icons.local_shipping_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      label: const Text(
                                        'Track Order',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
      loading: () => const Center(
        child: CupertinoActivityIndicator(radius: 14),
      ),
      error: (err, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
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
                'Error loading orders: $err',
                style: TextStyle(color: context.colors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleCancelOrder(
    BuildContext context,
    WidgetRef ref,
    OrderModel order,
  ) async {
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
      final res =
          await ref.read(orderRepositoryProvider).cancelOrderByCustomer(order.id);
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
  }

  void _handleReview(BuildContext context, OrderModel order) {
    if (order.items.isEmpty) return;
    if (order.items.length == 1) {
      context.push(
        RoutePaths.customerReview
            .replaceAll(':orderId', order.id)
            .replaceAll(':productId', order.items.first.productId)
            .replaceAll(':shopId', order.shopId),
      );
    } else {
      showModalBottomSheet(
        context: context,
        backgroundColor: context.colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Select item to review',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              Divider(height: 1, thickness: 0.5, color: context.colors.divider),
              for (final item in order.items)
                ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: item.primaryImageUrl != null
                        ? AppImage(
                            item.primaryImageUrl!,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            width: 44,
                            height: 44,
                            color: context.colors.surfaceVariant,
                            child: const Icon(
                              Icons.shopping_bag_rounded,
                              size: 20,
                            ),
                          ),
                  ),
                  title: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('৳${item.finalPrice}'),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push(
                      RoutePaths.customerReview
                          .replaceAll(':orderId', order.id)
                          .replaceAll(':productId', item.productId)
                          .replaceAll(':shopId', order.shopId),
                    );
                  },
                ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      );
    }
  }

  Future<void> _handleReorder(
    BuildContext context,
    WidgetRef ref,
    OrderModel order,
  ) async {
    try {
      await ref.read(cartProvider.notifier).reorder(order);
      if (context.mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Items added to bag!',
          type: SnackbarType.success,
        );
        context.go(RoutePaths.customerCart);
      }
    } catch (e) {
      if (e.toString().contains('DIFFERENT_SHOP')) {
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Replace Shopping Bag?'),
              content: const Text(
                'Your bag contains items from another store. Do you want to clear it and reorder from this store instead?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await ref.read(cartProvider.notifier).clearCart();
                    await ref.read(cartProvider.notifier).reorder(order);
                    if (context.mounted) {
                      ChawaSnackbar.show(
                        context,
                        message: 'Bag replaced & items added!',
                        type: SnackbarType.success,
                      );
                      context.go(RoutePaths.customerCart);
                    }
                  },
                  child: const Text('Replace & Add to Bag'),
                ),
              ],
            ),
          );
        }
      } else {
        if (context.mounted) {
          ChawaSnackbar.show(
            context,
            message: 'Could not reorder: $e',
            type: SnackbarType.error,
          );
        }
      }
    }
  }
}
