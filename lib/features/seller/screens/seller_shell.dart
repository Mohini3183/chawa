import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// Seller Shell: Bottom Navigation Bar (Apple HIG Polished)
class SellerShell extends StatelessWidget {
  final Widget child;

  const SellerShell({super.key, required this.child});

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
              color: context.colors.surface.withValues(alpha: 0.85),
              border: Border(
                top: BorderSide(
                  color: context.colors.border.withValues(alpha: 0.4),
                  width: 0.5,
                ),
              ),
            ),
            child: NavigationBar(
              backgroundColor: Colors.transparent,
              indicatorColor: AppColors.primary.withValues(alpha: 0.15),
              elevation: 0,
              height: 64,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              selectedIndex: _calculateSelectedIndex(context),
              onDestinationSelected: (index) {
                HapticFeedback.selectionClick();
                _onItemTapped(index, context);
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_rounded, color: AppColors.primary),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2_rounded, color: AppColors.primary),
                  label: 'Products',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long_rounded, color: AppColors.primary),
                  label: 'Orders',
                ),
                NavigationDestination(
                  icon: Icon(Icons.tune_rounded),
                  selectedIcon: Icon(Icons.tune_rounded, color: AppColors.primary),
                  label: 'Settings',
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
    if (location.startsWith('/seller/dashboard')) return 0;
    if (location.startsWith('/seller/products')) return 1;
    if (location.startsWith('/seller/orders')) return 2;
    if (location.startsWith('/seller/settings')) return 3;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go(RoutePaths.sellerDashboard);
        break;
      case 1:
        context.go(RoutePaths.sellerProducts);
        break;
      case 2:
        context.go(RoutePaths.sellerOrders);
        break;
      case 3:
        context.go(RoutePaths.sellerSettings);
        break;
    }
  }
}
