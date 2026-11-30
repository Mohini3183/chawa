import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../providers/cart_providers.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// Customer bottom navigation shell.
///
/// Home · Videos · Search · Cart · Profile
/// Preserves state independently in each tab and includes persistent Apple-style quick cart pill.
class CustomerShell extends ConsumerWidget {
  final Widget child;

  const CustomerShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final selectedIndex = _getSelectedIndex(context);

    return Scaffold(
      extendBody: selectedIndex == 1, // Only full-screen reels tab flows behind the frosted tab bar
      body: child,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Persistent Floating Cart Pill (C6) when cart has items and user is not on Cart tab
          if (cart.isNotEmpty && selectedIndex != 3)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    context.go(RoutePaths.customerCart);
                  },
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1C1E).withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                        width: 0.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.shopping_bag_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '${cart.totalItems} item${cart.totalItems > 1 ? 's' : ''} in bag',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    width: 3,
                                    height: 3,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.5),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      cart.shopName ?? 'From Store',
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.75),
                                        fontSize: 12,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Tap to review bag & checkout',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '৳${cart.subtotal.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white70,
                          size: 14,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Apple Translucent Frosted Navigation Bar
          ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: context.colors.surface.withValues(alpha: 0.85),
                  border: Border(
                    top: BorderSide(
                      color: context.colors.border.withValues(alpha: 0.35),
                      width: 0.5,
                    ),
                  ),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: NavigationBar(
                      backgroundColor: Colors.transparent,
                      indicatorColor: Colors.transparent,
                      elevation: 0,
                      height: 60,
                      selectedIndex: selectedIndex,
                      onDestinationSelected: (index) =>
                          _onTabSelected(context, index),
                      destinations: [
                        const NavigationDestination(
                          icon: Icon(Icons.storefront_outlined),
                          selectedIcon: Icon(
                            Icons.storefront_rounded,
                            color: AppColors.primary,
                          ),
                          label: 'Home',
                        ),
                        const NavigationDestination(
                          icon: Icon(Icons.play_circle_outline_rounded),
                          selectedIcon: Icon(
                            Icons.play_circle_fill_rounded,
                            color: AppColors.primary,
                          ),
                          label: 'Reels',
                        ),
                        const NavigationDestination(
                          icon: Icon(Icons.search_rounded),
                          selectedIcon: Icon(
                            Icons.search_rounded,
                            color: AppColors.primary,
                          ),
                          label: 'Search',
                        ),
                        NavigationDestination(
                          icon: Badge(
                            isLabelVisible: cart.isNotEmpty,
                            backgroundColor: AppColors.primary,
                            label: Text(
                              '${cart.totalItems}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 10),
                            ),
                            child: const Icon(Icons.shopping_bag_outlined),
                          ),
                          selectedIcon: Badge(
                            isLabelVisible: cart.isNotEmpty,
                            backgroundColor: AppColors.primary,
                            label: Text(
                              '${cart.totalItems}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 10),
                            ),
                            child: const Icon(
                              Icons.shopping_bag_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          label: 'Bag',
                        ),
                        const NavigationDestination(
                          icon: Icon(Icons.person_outline_rounded),
                          selectedIcon: Icon(
                            Icons.person_rounded,
                            color: AppColors.primary,
                          ),
                          label: 'Profile',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _getSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith(RoutePaths.customerVideoFeed)) return 1;
    if (location.startsWith(RoutePaths.customerSearch)) return 2;
    if (location.startsWith(RoutePaths.customerCart)) return 3;
    if (location.startsWith(RoutePaths.customerProfile)) return 4;
    return 0;
  }

  void _onTabSelected(BuildContext context, int index) {
    HapticFeedback.selectionClick();
    switch (index) {
      case 0:
        context.go(RoutePaths.customerHome);
        break;
      case 1:
        context.go(RoutePaths.customerVideoFeed);
        break;
      case 2:
        context.go(RoutePaths.customerSearch);
        break;
      case 3:
        context.go(RoutePaths.customerCart);
        break;
      case 4:
        context.go(RoutePaths.customerProfile);
        break;
    }
  }
}

