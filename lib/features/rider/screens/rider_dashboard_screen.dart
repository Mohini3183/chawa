import 'dart:async';
import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../data/models/order_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/rider_repository.dart';
import '../../../data/repositories/order_repository.dart';
import '../../customer/widgets/dynamic_greeting_banner.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// R2: Rider Dashboard Screen (Polished to Apple HIG)
/// Features: Online/Offline toggle, active-delivery card, available request count,
/// today's completed deliveries, today's earnings, notification bell.
class RiderDashboardScreen extends ConsumerStatefulWidget {
  const RiderDashboardScreen({super.key});

  @override
  ConsumerState<RiderDashboardScreen> createState() =>
      _RiderDashboardScreenState();
}

class _RiderDashboardScreenState extends ConsumerState<RiderDashboardScreen> {
  bool _isOnline = false;
  bool _isLoading = true;
  StreamSubscription<bool>? _onlineStatusSub;
  Map<String, dynamic> _stats = {
    'todayEarnings': 0,
    'completedCount': 0,
    'totalEarnings': 0,
    'avgPerDelivery': 0,
  };
  int _availableCount = 0;
  OrderModel? _activeOrder;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _subscribeOnlineStatus();
  }

  @override
  void dispose() {
    _onlineStatusSub?.cancel();
    super.dispose();
  }

  void _subscribeOnlineStatus() {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;
    _onlineStatusSub = ref
        .read(riderRepositoryProvider)
        .watchOnlineStatus(user.uid)
        .listen((isOnline) {
      if (mounted) setState(() => _isOnline = isOnline);
    });
  }

  Future<void> _loadDashboard() async {
    setState(() => _isLoading = true);
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;

    final riderRepo = ref.read(riderRepositoryProvider);
    final orderRepo = ref.read(orderRepositoryProvider);

    // Fetch stats
    final statsResult = await riderRepo.getRiderStats(user.uid);
    // Fetch active order
    final activeResult = await riderRepo.getRiderActiveOrder(user.uid);
    // Fetch available orders count
    final availableResult = await orderRepo.getAvailableOrders();

    if (mounted) {
      setState(() {
        if (statsResult.isSuccess) _stats = statsResult.value!;
        if (activeResult.isSuccess) _activeOrder = activeResult.value;
        if (availableResult.isSuccess) {
          _availableCount = availableResult.value!.data.length;
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleOnline(bool value) async {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;

    // Rider with active delivery cannot go offline
    if (!value && _activeOrder != null) {
      ChawaSnackbar.show(
        context,
        message: 'Cannot go offline while you have an active delivery in progress.',
        type: SnackbarType.warning,
      );
      return;
    }

    setState(() => _isOnline = value);
    final result = await ref
        .read(riderRepositoryProvider)
        .setOnlineStatus(user.uid, value);
    if (result.isFailure && mounted) {
      setState(() => _isOnline = !value);
      ChawaSnackbar.show(
        context,
        message: result.error ?? 'Failed to update status',
        type: SnackbarType.error,
      );
    }
  }

  void _confirmLogout() {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Sign Out'),
        content: const Padding(
          padding: EdgeInsets.only(top: 8.0),
          child: Text(
            'Are you sure you want to sign out of your rider account?',
            style: TextStyle(fontSize: 13),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(authRepositoryProvider).logout();
              if (mounted) context.go(RoutePaths.welcome);
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authRepositoryProvider).currentUser;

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
              title: Text(
                user?.displayName != null && user!.displayName!.isNotEmpty
                    ? user.displayName!
                    : 'Rider Hub',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                  color: context.colors.textPrimary,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.storefront_rounded, size: 20),
                  tooltip: 'Customer Storefront',
                  onPressed: () => context.go(RoutePaths.customerHome),
                ),
                IconButton(
                  icon: const Icon(Icons.notifications_rounded, size: 20),
                  tooltip: 'Notifications',
                  onPressed: () => context.push(RoutePaths.globalNotifications),
                ),
                IconButton(
                  icon: const Icon(Icons.logout_rounded, size: 20),
                  tooltip: 'Sign Out',
                  onPressed: _confirmLogout,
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
        child: _isLoading
            ? const Center(
                child: CupertinoActivityIndicator(radius: 14),
              )
            : RefreshIndicator(
                onRefresh: _loadDashboard,
                child: Center(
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DynamicGreetingBanner(userName: user?.displayName),
                          const SizedBox(height: 14),
                          // Online/Offline Status Toggle Card (Apple Card)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _isOnline
                                  ? const Color(0xFF34C759).withValues(alpha: 0.08)
                                  : context.colors.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: _isOnline
                                    ? const Color(0xFF34C759).withValues(alpha: 0.4)
                                    : context.colors.border.withValues(alpha: 0.5),
                                width: 0.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: _isOnline
                                        ? const Color(0xFF34C759).withValues(alpha: 0.15)
                                        : context.colors.surfaceVariant,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    _isOnline
                                        ? Icons.power_settings_new_rounded
                                        : Icons.power_off_rounded,
                                    color: _isOnline
                                        ? const Color(0xFF34C759)
                                        : context.colors.textSecondary,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            _isOnline ? 'Online' : 'Offline',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 16,
                                              letterSpacing: -0.3,
                                              color: _isOnline
                                                  ? const Color(0xFF34C759)
                                                  : context.colors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: _isOnline
                                                  ? const Color(0xFF34C759)
                                                  : context.colors.textSecondary
                                                      .withValues(alpha: 0.5),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _isOnline
                                            ? 'Ready to accept incoming deliveries'
                                            : 'Go online to receive order dispatches',
                                        style: TextStyle(
                                          color: context.colors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                CupertinoSwitch(
                                  value: _isOnline,
                                  onChanged: _toggleOnline,
                                  activeTrackColor: const Color(0xFF34C759),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Active Delivery Banner (if any)
                          if (_activeOrder != null) ...[
                            InkWell(
                              onTap: () => context.go(RoutePaths.riderActiveDelivery),
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(0xFFFF9500).withValues(alpha: 0.12),
                                      AppColors.primary.withValues(alpha: 0.12),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFFF9500).withValues(alpha: 0.5),
                                    width: 0.5,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFF9500).withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.delivery_dining_rounded,
                                        size: 26,
                                        color: Color(0xFFFF9500),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Text(
                                                'ACTIVE DELIVERY',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFFFF9500),
                                                  fontSize: 11,
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFFF9500),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  _activeOrder!.status.displayName,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Order #${_activeOrder!.id.substring(0, 8).toUpperCase()}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15,
                                              letterSpacing: -0.3,
                                              color: context.colors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          Text(
                                            _activeOrder!.deliveryAddress['area'] ??
                                                'Customer Destination',
                                            style: TextStyle(
                                              color: context.colors.textSecondary,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 14,
                                      color: context.colors.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],

                          // Available Orders Quick Banner
                          InkWell(
                            onTap: () => context.go(RoutePaths.riderAvailableOrders),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: context.colors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: context.colors.border.withValues(alpha: 0.5),
                                  width: 0.5,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          Icons.inbox_rounded,
                                          color: AppColors.primary,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Available Orders Queue',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                          letterSpacing: -0.2,
                                          color: context.colors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _availableCount > 0
                                          ? AppColors.primary
                                          : context.colors.surfaceVariant,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '$_availableCount',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                        color: _availableCount > 0
                                            ? Colors.white
                                            : context.colors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 26),

                          // Section: Today's Performance
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 10),
                            child: Text(
                              'TODAY\'S PERFORMANCE',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                                color: context.colors.textSecondary,
                              ),
                            ),
                          ),

                          // Stats Grid
                          Row(
                            children: [
                              Expanded(
                                child: _buildStatCard(
                                  'Today\'s Earnings',
                                  '৳${_stats['todayEarnings'] ?? 0}',
                                  Icons.account_balance_wallet_rounded,
                                  const Color(0xFF34C759),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildStatCard(
                                  'Completed Deliveries',
                                  '${_stats['completedCount'] ?? 0}',
                                  Icons.check_circle_rounded,
                                  const Color(0xFF007AFF),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 0, height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildStatCard(
                                  'Total Rider Balance',
                                  '৳${_stats['totalEarnings'] ?? 0}',
                                  Icons.savings_rounded,
                                  const Color(0xFFFF9500),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildStatCard(
                                  'Rider Rating',
                                  '${_stats['rating'] ?? 5.0} ★',
                                  Icons.star_rounded,
                                  const Color(0xFFFF9500),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 26),

                          // Quick Support Button
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  context.push(RoutePaths.riderHelp),
                              icon: const Icon(Icons.support_agent_rounded, size: 20),
                              label: const Text(
                                'Rider Support & Safety Desk',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(
                                  color: AppColors.primary,
                                  width: 1.2,
                                ),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.colors.textSecondary,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
