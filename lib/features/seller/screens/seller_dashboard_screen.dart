import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/route_names.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/models/order_model.dart';
import '../../chat/providers/chat_providers.dart';
import '../providers/seller_management_providers.dart';
import '../../customer/widgets/dynamic_greeting_banner.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// S5: Seller Dashboard Screen (Apple HIG Polished)
/// Shows real stats from Firestore, quick actions, and shop toggle.
class SellerDashboardScreen extends ConsumerStatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  ConsumerState<SellerDashboardScreen> createState() =>
      _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends ConsumerState<SellerDashboardScreen> {
  Map<String, int> _orderCounts = {};
  int _productCount = 0;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final shopId = await ref.read(currentShopIdProvider.future);
      if (shopId == null) return;

      final user = ref.read(authRepositoryProvider).currentUser;
      if (user == null) return;

      // Load order counts
      final orderResult = await ref
          .read(orderRepositoryProvider)
          .getSellerOrderCounts(user.uid);
      if (orderResult.isSuccess) {
        _orderCounts = orderResult.value!;
      }

      // Load product count
      final productResult = await ref
          .read(productRepositoryProvider)
          .getShopProducts(shopId);
      if (productResult.isSuccess) {
        _productCount = productResult.value!.data.length;
      }
    } catch (e) {
      _error = 'Failed to load dashboard: $e';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authRepositoryProvider).currentUser;
    final chatThreadsState = ref.watch(userChatThreadsProvider);
    final unreadCount = chatThreadsState.when(
      data: (threads) => threads
          .where((t) => t.lastSenderId != user?.uid && t.lastMessage.isNotEmpty)
          .length,
      loading: () => 0,
      error: (err, stack) => 0,
    );

    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight + 16;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 80;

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
                title: Text(
                  'Hi, ${user?.displayName ?? 'Seller'}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    letterSpacing: -0.4,
                    color: context.colors.textPrimary,
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.storefront_rounded, size: 22),
                    tooltip: 'Customer Storefront',
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      context.go(RoutePaths.customerHome);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.notifications_rounded, size: 22),
                    tooltip: 'Notifications',
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      context.push(RoutePaths.globalNotifications);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout_rounded, size: 22),
                    tooltip: 'Sign Out',
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      final confirm = await showCupertinoDialog<bool>(
                        context: context,
                        builder: (ctx) => CupertinoAlertDialog(
                          title: const Text('Sign Out'),
                          content: const Padding(
                            padding: EdgeInsets.only(top: 8.0),
                            child: Text('Are you sure you want to sign out?'),
                          ),
                          actions: [
                            CupertinoDialogAction(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel'),
                            ),
                            CupertinoDialogAction(
                              isDestructiveAction: true,
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Sign Out'),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        ref.read(authRepositoryProvider).logout();
                        if (context.mounted) context.go(RoutePaths.welcome);
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: RefreshIndicator(
            onRefresh: _loadDashboardData,
            color: AppColors.primary,
            child: _isLoading
                ? const Center(child: CupertinoActivityIndicator(radius: 14))
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: AppColors.destructive
                                      .withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.error_outline_rounded,
                                  color: AppColors.destructive,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _error!,
                                style: const TextStyle(
                                  color: AppColors.destructive,
                                  fontWeight: FontWeight.w600,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 20),
                              FilledButton.icon(
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  _loadDashboardData();
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SingleChildScrollView(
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
                            DynamicGreetingBanner(userName: user?.displayName),
                            const SizedBox(height: 16),
                            // Stats Grid
                            GridView.count(
                              crossAxisCount: 2,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              childAspectRatio: 1.3,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              children: [
                                _buildStatCard(
                                  'Total Sales',
                                  '৳${_orderCounts['_totalSales'] ?? 0}',
                                  Icons.trending_up_rounded,
                                  AppColors.primary,
                                ),
                                _buildStatCard(
                                  'New Orders',
                                  '${_orderCounts[OrderStatus.placed.name] ?? 0}',
                                  Icons.receipt_long_rounded,
                                  AppColors.accentDark,
                                ),
                                _buildStatCard(
                                  'Active Products',
                                  '$_productCount',
                                  Icons.inventory_2_rounded,
                                  const Color(0xFF007AFF),
                                ),
                                _buildStatCard(
                                  'Completed',
                                  '${_orderCounts['_completedCount'] ?? 0}',
                                  Icons.check_circle_rounded,
                                  AppColors.success,
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // Prominent Customer Messages / Chat Card
                            Container(
                              decoration: BoxDecoration(
                                color: context.colors.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: context.colors.border
                                      .withValues(alpha: 0.6),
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
                                child: InkWell(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    context.push(RoutePaths.sellerChat);
                                  },
                                  borderRadius: BorderRadius.circular(18),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: AppColors.primary
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          child: const Icon(
                                            Icons.chat_bubble_rounded,
                                            color: AppColors.primary,
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    'Customer Messages',
                                                    style: TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      letterSpacing: -0.3,
                                                      color: context
                                                          .colors.textPrimary,
                                                    ),
                                                  ),
                                                  if (unreadCount > 0) ...[
                                                    const SizedBox(width: 8),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 8,
                                                        vertical: 2,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: AppColors
                                                            .unreadBadge,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(10),
                                                      ),
                                                      child: Text(
                                                        '$unreadCount New',
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                unreadCount > 0
                                                    ? 'You have $unreadCount unread customer inquiries waiting for reply.'
                                                    : 'Chat directly with customers regarding products and orders.',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: context
                                                      .colors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          color: context.colors.textTertiary,
                                          size: 22,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Quick Actions
                            Text(
                              'Quick Actions',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                    color: context.colors.textPrimary,
                                  ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildActionCard(
                                    'Post Product',
                                    Icons.add_box_rounded,
                                    () => context.push(RoutePaths.sellerAddProduct),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildActionCard(
                                    'New Orders',
                                    Icons.receipt_long_rounded,
                                    () => context.go(RoutePaths.sellerOrders),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildActionCard(
                                    'Analytics',
                                    Icons.analytics_rounded,
                                    () => context.push(RoutePaths.sellerAnalytics),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildActionCard(
                                    'Shop Settings',
                                    Icons.settings_rounded,
                                    () => context.go(RoutePaths.sellerSettings),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildActionCard(
                                    'Earnings',
                                    Icons.account_balance_wallet_rounded,
                                    () => context.push(RoutePaths.sellerEarnings),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildActionCard(
                                    'Shop Reels',
                                    Icons.video_library_rounded,
                                    () => context.push(RoutePaths.sellerVideos),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildActionCard(
                                    'Storefront',
                                    Icons.storefront_rounded,
                                    () => context.go(RoutePaths.customerHome),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildActionCard(
                                    'Reels Feed',
                                    Icons.play_circle_fill_rounded,
                                    () => context.go(RoutePaths.customerVideoFeed),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            // Processing orders summary
                            if ((_orderCounts[OrderStatus.accepted.name] ?? 0) >
                                    0 ||
                                (_orderCounts[OrderStatus.packed.name] ?? 0) >
                                    0)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: context.colors.surface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: context.colors.border
                                        .withValues(alpha: 0.6),
                                    width: 0.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.03),
                                      blurRadius: 10,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Orders In Progress',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: -0.3,
                                                color:
                                                    context.colors.textPrimary,
                                              ),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            HapticFeedback.lightImpact();
                                            context.go(RoutePaths.sellerOrders);
                                          },
                                          child: const Text(
                                            'View All',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    _buildProgressRow(
                                      'Accepted',
                                      _orderCounts[OrderStatus.accepted.name] ??
                                          0,
                                      AppColors.statusAccepted,
                                    ),
                                    _buildProgressRow(
                                      'Packed',
                                      _orderCounts[OrderStatus.packed.name] ??
                                          0,
                                      AppColors.statusPacked,
                                    ),
                                    _buildProgressRow(
                                      'Ready for Pickup',
                                      _orderCounts[OrderStatus
                                              .readyForPickup.name] ??
                                          0,
                                      AppColors.statusReady,
                                    ),
                                  ],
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

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(
              color: context.colors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(String title, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: context.colors.border.withValues(alpha: 0.6),
            width: 0.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: AppColors.primary, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: context.colors.textPrimary,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: context.colors.textTertiary,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressRow(String label, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: context.colors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Text(
            '$count',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
