import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C40: Admin Shell Route
/// Apple HIG-styled Navigation Bar for platform administrators.
class AdminShell extends StatelessWidget {
  final Widget child;

  const AdminShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 800;
    final selectedIndex = _calculateSelectedIndex(context);

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: selectedIndex,
              onDestinationSelected: (index) => _onItemTapped(index, context),
              labelType: NavigationRailLabelType.all,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              selectedLabelTextStyle: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
              unselectedLabelTextStyle: TextStyle(
                color: context.colors.textTertiary,
                fontSize: 11,
              ),
              selectedIconTheme: const IconThemeData(color: AppColors.primary),
              unselectedIconTheme: IconThemeData(
                color: context.colors.textTertiary,
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_rounded),
                  selectedIcon: Icon(Icons.dashboard_rounded),
                  label: Text('Dashboard'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.category_rounded),
                  selectedIcon: Icon(Icons.category_rounded),
                  label: Text('Categories'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.verified_user_rounded),
                  selectedIcon: Icon(Icons.verified_user_rounded),
                  label: Text('Approvals'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.storefront_rounded),
                  selectedIcon: Icon(Icons.storefront_rounded),
                  label: Text('Entities'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.tune_rounded),
                  selectedIcon: Icon(Icons.tune_rounded),
                  label: Text('Settings'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.history_rounded),
                  selectedIcon: Icon(Icons.history_rounded),
                  label: Text('Audit Logs'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.support_agent_rounded),
                  selectedIcon: Icon(Icons.support_agent_rounded),
                  label: Text('Help Desk'),
                ),
              ],
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              color: context.colors.border,
            ),
            Expanded(child: child),
          ],
        ),
      );
    }

    final navBarIndex = selectedIndex < 5 ? selectedIndex : 0;
    return Scaffold(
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
            child: BottomNavigationBar(
              currentIndex: navBarIndex,
              onTap: (index) => _onItemTapped(index, context),
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              elevation: 0,
              selectedItemColor: AppColors.primary,
              unselectedItemColor: context.colors.textTertiary,
              selectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 10,
                letterSpacing: -0.2,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 10,
                letterSpacing: -0.2,
              ),
              showSelectedLabels: true,
              showUnselectedLabels: true,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard_rounded),
                  activeIcon: Icon(Icons.dashboard_rounded),
                  label: 'Dashboard',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.category_rounded),
                  activeIcon: Icon(Icons.category_rounded),
                  label: 'Categories',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.verified_user_rounded),
                  activeIcon: Icon(Icons.verified_user_rounded),
                  label: 'Approvals',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.storefront_rounded),
                  activeIcon: Icon(Icons.storefront_rounded),
                  label: 'Entities',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.tune_rounded),
                  activeIcon: Icon(Icons.tune_rounded),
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
    if (location.startsWith('/admin/dashboard')) return 0;
    if (location.startsWith('/admin/categories')) return 1;
    if (location.startsWith('/admin/verifications')) return 2;
    if (location.startsWith('/admin/entities') ||
        location.startsWith('/admin/users') ||
        location.startsWith('/admin/sellers') ||
        location.startsWith('/admin/riders') ||
        location.startsWith('/admin/orders') ||
        location.startsWith('/admin/products')) {
      return 3;
    }
    if (location.startsWith('/admin/settings')) return 4;
    if (location.startsWith('/admin/audit-logs')) return 5;
    if (location.startsWith('/admin/complaints')) return 6;
    return 0; // Default
  }

  void _onItemTapped(int index, BuildContext context) {
    HapticFeedback.selectionClick();
    switch (index) {
      case 0:
        context.go(RoutePaths.adminDashboard);
        break;
      case 1:
        context.go(RoutePaths.adminCategories);
        break;
      case 2:
        context.go(RoutePaths.adminVerifications);
        break;
      case 3:
        context.go(RoutePaths.adminEntities);
        break;
      case 4:
        context.go(RoutePaths.adminSettings);
        break;
      case 5:
        context.go(RoutePaths.adminAuditLogs);
        break;
      case 6:
        context.go(RoutePaths.adminComplaints);
        break;
      default:
        context.go(RoutePaths.adminDashboard);
        break;
    }
  }
}
