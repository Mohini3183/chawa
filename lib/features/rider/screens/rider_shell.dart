import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import 'package:go_router/go_router.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import 'package:chawa/app/theme/chawa_colors.dart';


/// C32: Rider Shell Route
/// Bottom Navigation Bar for the Delivery Rider experience.
class RiderShell extends StatelessWidget {
  final Widget child;

  const RiderShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: child,
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              color: context.colors.surface.withValues(alpha: 0.82),
              border: Border(
                top: BorderSide(
                  color: context.colors.border.withValues(alpha: 0.35),
                  width: 0.5,
                ),
              ),
            ),
            child: NavigationBar(
              backgroundColor: Colors.transparent,
              indicatorColor: AppColors.primary.withValues(alpha: 0.15),
              elevation: 0,
              selectedIndex: _calculateSelectedIndex(context),
              onDestinationSelected: (index) => _onItemTapped(index, context),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.speed_rounded),
                  selectedIcon: Icon(Icons.speed_rounded, color: AppColors.primary),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.format_list_bulleted_rounded),
                  selectedIcon: Icon(Icons.format_list_bulleted_rounded, color: AppColors.primary),
                  label: 'Available',
                ),
                NavigationDestination(
                  icon: Icon(Icons.delivery_dining_rounded),
                  selectedIcon: Icon(Icons.delivery_dining_rounded, color: AppColors.primary),
                  label: 'Active',
                ),
                NavigationDestination(
                  icon: Icon(Icons.account_balance_wallet_rounded),
                  selectedIcon: Icon(Icons.account_balance_wallet_rounded, color: AppColors.primary),
                  label: 'Earnings',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_rounded),
                  selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/rider/dashboard')) return 0;
    if (location.startsWith('/rider/orders')) return 1;
    if (location.startsWith('/rider/active') ||
        location.startsWith('/rider/deliveries')) {
      return 2;
    }
    if (location.startsWith('/rider/earnings')) return 3;
    if (location.startsWith('/rider/profile')) return 4;
    return 0; // Default
  }

  void _onItemTapped(int index, BuildContext context) {
    HapticFeedback.selectionClick();
    switch (index) {
      case 0:
        context.go(RoutePaths.riderDashboard);
        break;
      case 1:
        context.go(RoutePaths.riderAvailableOrders);
        break;
      case 2:
        context.go(RoutePaths.riderActiveDelivery);
        break;
      case 3:
        context.go(RoutePaths.riderEarnings);
        break;
      case 4:
        context.go(RoutePaths.riderProfile);
        break;
    }
  }
}
