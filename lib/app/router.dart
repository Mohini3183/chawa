import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'route_names.dart';
import '../data/repositories/auth_repository.dart';
import '../data/models/enums/user_role.dart';
import '../data/models/enums/account_status.dart';
import '../data/models/enums/verification_status.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/auth/screens/onboarding_screen.dart';
import '../features/auth/screens/welcome_screen.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/customer_register_screen.dart';
import '../features/auth/screens/seller_register_screen.dart';
import '../features/auth/screens/rider_register_screen.dart';
import '../features/auth/screens/forgot_password_screen.dart';
import '../features/auth/screens/account_restricted_screen.dart';
import '../features/customer/screens/customer_shell.dart';
import '../features/customer/screens/customer_home_screen.dart';
import '../features/customer/screens/search_landing_screen.dart';
import '../features/customer/screens/search_results_screen.dart';
import '../features/customer/screens/category_browser_screen.dart';
import '../features/customer/screens/verified_shops_screen.dart';
import '../features/customer/screens/product_list_screen.dart';
import '../features/customer/screens/video_feed_screen.dart';
import '../features/customer/screens/cart_screen.dart';
import '../features/customer/screens/customer_profile_screen.dart';
import '../features/customer/screens/order_history_screen.dart';
import '../features/customer/screens/review_screen.dart';
import '../features/customer/screens/product_details_screen.dart';
import '../features/customer/screens/shop_profile_screen.dart';
import '../features/customer/screens/checkout_screen.dart';
import '../features/customer/screens/payment_screen.dart';
import '../features/customer/screens/order_confirmation_screen.dart';
import '../features/customer/screens/order_tracking_screen.dart';
import '../features/customer/screens/customer_settings_screen.dart';
import '../features/customer/screens/customer_help_screen.dart';
import '../features/customer/screens/wishlist_screen.dart';
import '../features/customer/screens/ai_search_screen.dart';

import '../features/seller/screens/seller_verification_screen.dart';
import '../features/seller/screens/seller_verification_status_screen.dart';
import '../features/seller/screens/seller_dashboard_screen.dart';
import '../features/seller/screens/seller_shell.dart';
import '../features/seller/screens/seller_shop_preview_screen.dart';
import '../features/seller/screens/seller_inventory_screen.dart';

import '../features/seller/screens/shop_settings_screen.dart';
import '../features/seller/screens/product_management_screen.dart';
import '../features/seller/screens/add_edit_product_screen.dart';
import '../features/seller/screens/video_management_screen.dart';
import '../features/seller/screens/upload_video_screen.dart';
import '../features/seller/screens/seller_orders_screen.dart';
import '../features/seller/screens/seller_promotions_screen.dart';
import '../features/seller/screens/seller_analytics_screen.dart';
import '../features/seller/screens/seller_earnings_screen.dart';
import '../features/seller/screens/seller_help_screen.dart';
import '../features/rider/screens/rider_shell.dart';
import '../features/rider/screens/rider_dashboard_screen.dart';
import '../features/rider/screens/rider_pending_screen.dart';
import '../features/rider/screens/available_orders_screen.dart';
import '../features/rider/screens/active_delivery_screen.dart';
import '../features/rider/screens/rider_earnings_screen.dart';
import '../features/rider/screens/delivery_details_screen.dart';
import '../features/rider/screens/rider_profile_screen.dart';
import '../features/rider/screens/rider_settings_screen.dart';
import '../features/rider/screens/rider_help_screen.dart';
import '../features/chat/screens/chat_list_screen.dart';
import '../features/chat/screens/chat_thread_screen.dart';
import '../features/notifications/screens/notifications_screen.dart';
import '../features/admin/screens/admin_shell.dart';
import '../features/admin/screens/admin_dashboard_screen.dart';
import '../features/admin/screens/admin_verifications_screen.dart';
import '../features/admin/screens/admin_entities_screen.dart';
import '../features/admin/screens/admin_help_desk_screen.dart';
import '../features/admin/screens/admin_promotions_screen.dart';
import '../features/admin/screens/admin_settings_screen.dart';
import '../features/admin/screens/admin_products_screen.dart';
import '../features/admin/screens/admin_orders_screen.dart';
import '../features/admin/screens/admin_videos_screen.dart';
import '../features/admin/screens/admin_categories_screen.dart';
import '../features/admin/screens/admin_notifications_screen.dart';
import '../features/admin/screens/admin_audit_logs_screen.dart';
import '../features/admin/screens/admin_analytics_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _customerShellKey = GlobalKey<NavigatorState>(
  debugLabel: 'customerShell',
);
final _sellerShellKey = GlobalKey<NavigatorState>(debugLabel: 'sellerShell');
final _adminShellKey = GlobalKey<NavigatorState>(debugLabel: 'adminShell');
final _riderShellKey = GlobalKey<NavigatorState>(debugLabel: 'riderShell');

final GlobalKey<NavigatorState> globalRootNavigatorKey = _rootNavigatorKey;

/// GoRouter provider with role-based shell routes and guards.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: RoutePaths.splash,
    debugLogDiagnostics: true,
    redirect: (context, state) async {
      final path = state.uri.path;

      if (path == RoutePaths.splash ||
          path == RoutePaths.onboarding ||
          path == RoutePaths.welcome ||
          path == RoutePaths.login ||
          path == RoutePaths.registerCustomer ||
          path == RoutePaths.registerSeller ||
          path == RoutePaths.registerRider ||
          path == RoutePaths.forgotPassword ||
          path == RoutePaths.restricted ||
          path == RoutePaths.riderPendingStatus) {
        return null;
      }

      final user = FirebaseAuth.instance.currentUser;
      final isProtectedRoleRoute =
          path.startsWith('/seller') ||
          path.startsWith('/rider') ||
          path.startsWith('/admin');

      if (user == null) {
        return RoutePaths.welcome;
      }

      // 1. For ALL authenticated users, verify account status (New #2)
      final profileRes = await ref
          .read(authRepositoryProvider)
          .getCurrentUserProfile();
      if (profileRes.isFailure) {
        final err = profileRes.error.toString();
        if (err.contains('Profile not found') ||
            err.contains('Not authenticated')) {
          await FirebaseAuth.instance.signOut();
          return RoutePaths.welcome;
        }
        // If it's a transient network error, just let them stay on the current route
        // or show an error state later in the UI. For routing, we allow it.
        return null;
      }
      final userModel = profileRes.value!;

      if (userModel.accountStatus == AccountStatus.deleted) {
        await FirebaseAuth.instance.signOut();
        return RoutePaths.welcome;
      }
      if (userModel.accountStatus == AccountStatus.suspended ||
          userModel.accountStatus == AccountStatus.disabled) {
        return RoutePaths.restricted;
      }

      // 2. For protected role routes, verify role and verification status
      if (isProtectedRoleRoute) {
        if (path.startsWith('/seller')) {
          if (userModel.role == UserRole.customer) {
            if (path == RoutePaths.sellerVerification ||
                path == RoutePaths.sellerVerificationStatus) {
              return null; // Applicant allowed
            }
            return RoutePaths.customerHome;
          }
          if (userModel.role != UserRole.seller) {
            return RoutePaths.customerHome;
          }
          if (path != RoutePaths.sellerVerification &&
              path != RoutePaths.sellerVerificationStatus) {
            final vStatusStr = userModel.verificationStatus;
            if (vStatusStr != null) {
              final vStatus = VerificationStatus.fromString(vStatusStr);
              if (!vStatus.isApproved) {
                return RoutePaths.sellerVerification;
              }
            } else {
              return RoutePaths.sellerVerification;
            }
          }
        } else if (path.startsWith('/rider')) {
          if (userModel.role != UserRole.rider) {
            return RoutePaths.customerHome;
          }
          // Pending/rejected riders must see the pending status screen only
          final vStatus = userModel.verificationStatus;
          final isApprovedRider = userModel.accountStatus == AccountStatus.active &&
              vStatus != null && vStatus == 'approved';
          if (!isApprovedRider) {
            // Allow the pending-status route itself to avoid infinite redirect
            if (path == RoutePaths.riderPendingStatus) return null;
            return RoutePaths.riderPendingStatus;
          }
        } else if (path.startsWith('/admin')) {
          if (userModel.role != UserRole.admin) {
            return RoutePaths.customerHome;
          }

          if (path == RoutePaths.adminDashboard) {
            return null; // Dashboard is allowed for all admins
          }

          // Route-specific fail-closed permissions
          if (path.startsWith('/admin/users') &&
              !userModel.hasPermission('user.manage')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/sellers') &&
              !userModel.hasPermission('seller.manage')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/verifications') &&
              !userModel.hasPermission('seller.verify')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/riders') &&
              !userModel.hasPermission('user.manage')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/orders') &&
              !userModel.hasPermission('order.manage')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/products') &&
              !userModel.hasPermission('content.manage')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/videos') &&
              !userModel.hasPermission('content.manage')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/complaints') &&
              !userModel.hasPermission('support.manage') &&
              !userModel.hasPermission('content.manage')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/categories') &&
              !userModel.hasPermission('category.manage')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/promotions') &&
              !userModel.hasPermission('promotion.manage')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/settings') &&
              !userModel.hasPermission('settings.manage')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/roles') &&
              !userModel.hasPermission('settings.manage')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/audit') &&
              !userModel.hasPermission('audit.view')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/analytics') &&
              !userModel.hasPermission('system.view')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/notifications') &&
              !userModel.hasPermission('system.view')) {
            return RoutePaths.adminDashboard;
          }
          if (path.startsWith('/admin/entities') &&
              (!userModel.hasPermission('user.manage') &&
                  !userModel.hasPermission('seller.manage'))) {
            return RoutePaths.adminDashboard;
          }
        }
      } else {
        // For global/public-like routes accessed by an admin, verify explicit support permissions for chat
        if (path.startsWith('/chat') && userModel.role == UserRole.admin) {
          if (!userModel.hasPermission('support.manage')) {
            return RoutePaths.adminDashboard;
          }
        }
      }
      return null;
    },

    // Error page
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'Page not found',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'The requested resource could not be found.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go(RoutePaths.splash),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    ),

    routes: [
      // ─── Public Routes ───
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.onboarding,
        name: RouteNames.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.welcome,
        name: RouteNames.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.registerCustomer,
        name: RouteNames.registerCustomer,
        builder: (context, state) => const CustomerRegisterScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.registerSeller,
        name: RouteNames.registerSeller,
        builder: (context, state) => const SellerRegisterScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.registerRider,
        name: RouteNames.registerRider,
        builder: (context, state) => const RiderRegisterScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.forgotPassword,
        name: RouteNames.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.restricted,
        name: RouteNames.restricted,
        builder: (context, state) => const AccountRestrictedScreen(),
      ),

      // ─── Customer Shell ───
      ShellRoute(
        navigatorKey: _customerShellKey,
        builder: (context, state, child) => CustomerShell(child: child),
        routes: [
          GoRoute(
            path: RoutePaths.customerHome,
            name: RouteNames.customerHome,
            builder: (context, state) => const CustomerHomeScreen(),
          ),
          GoRoute(
            path: RoutePaths.customerSearch,
            name: RouteNames.customerSearch,
            builder: (context, state) => const SearchLandingScreen(),
          ),
          GoRoute(
            path: RoutePaths.customerVideoFeed,
            name: RouteNames.customerVideoFeed,
            builder: (context, state) => const VideoFeedScreen(),
          ),
          GoRoute(
            path: RoutePaths.customerCart,
            name: RouteNames.customerCart,
            builder: (context, state) => const CartScreen(),
          ),
          GoRoute(
            path: RoutePaths.customerProfile,
            name: RouteNames.customerProfile,
            builder: (context, state) => const CustomerProfileScreen(),
          ),
          GoRoute(
            path: RoutePaths.customerSearchResults,
            name: RouteNames.customerSearchResults,
            builder: (context, state) => const SearchResultsScreen(),
          ),
          GoRoute(
            path: RoutePaths.customerCategories,
            name: RouteNames.customerCategories,
            builder: (context, state) => const CategoryBrowserScreen(),
          ),
          GoRoute(
            path: RoutePaths.customerVerifiedShops,
            name: RouteNames.customerVerifiedShops,
            builder: (context, state) => const VerifiedShopsScreen(),
          ),
          GoRoute(
            path: RoutePaths.customerProductList,
            name: RouteNames.customerProductList,
            builder: (context, state) => ProductListScreen(
              categoryId: state.uri.queryParameters['categoryId'],
              categoryName: state.uri.queryParameters['categoryName'],
            ),
          ),
        ],
      ),

      // ─── Customer Detail Routes (outside shell for full-screen) ───
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerAiSearch,
        name: RouteNames.customerAiSearch,
        builder: (context, state) => AiSearchScreen(
          embedded: false,
          initialQuery: state.uri.queryParameters['q'],
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerProductDetails,
        name: RouteNames.customerProductDetails,
        builder: (context, state) =>
            ProductDetailsScreen(productId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/products/:id',
        redirect: (context, state) =>
            RoutePaths.productDetails(state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerShopProfile,
        name: RouteNames.customerShopProfile,
        builder: (context, state) =>
            ShopProfileScreen(shopId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/shops/:id',
        redirect: (context, state) =>
            RoutePaths.shopProfile(state.pathParameters['id'] ?? ''),
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerCheckout,
        name: RouteNames.customerCheckout,
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerPayment,
        name: RouteNames.customerPayment,
        builder: (context, state) {
          final orderId = state.uri.queryParameters['orderId'] ?? '';
          final amount =
              double.tryParse(state.uri.queryParameters['amount'] ?? '0') ??
              0.0;
          final description =
              state.uri.queryParameters['description'] ?? 'Chawa Order';
          return PaymentScreen(
            orderId: orderId,
            amount: amount,
            description: description,
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerOrderConfirmation,
        name: RouteNames.customerOrderConfirmation,
        builder: (context, state) =>
            OrderConfirmationScreen(orderId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerOrderTracking,
        name: RouteNames.customerOrderTracking,
        builder: (context, state) =>
            OrderTrackingScreen(orderId: state.pathParameters['id'] ?? ''),
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerOrderHistory,
        name: RouteNames.customerOrderHistory,
        builder: (context, state) => const OrderHistoryScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerWishlist,
        name: RouteNames.customerWishlist,
        builder: (context, state) => const WishlistScreen(),
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerReview,
        name: RouteNames.customerReview,
        builder: (context, state) {
          final orderId = state.pathParameters['orderId']!;
          final productId = state.pathParameters['productId']!;
          final shopId = state.pathParameters['shopId']!;
          return ReviewScreen(
            orderId: orderId,
            productId: productId,
            shopId: shopId,
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerSettings,
        name: RouteNames.customerSettings,
        builder: (context, state) => const CustomerSettingsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerHelpSupport,
        name: RouteNames.customerHelpSupport,
        builder: (context, state) => const CustomerHelpScreen(),
      ),

      // ─── Seller Phase 4 Routes ───
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerVerification,
        name: RouteNames.sellerVerification,
        builder: (context, state) => const SellerVerificationScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerVerificationStatus,
        name: RouteNames.sellerVerificationStatus,
        builder: (context, state) => const SellerVerificationStatusScreen(),
      ),
      // ─── Seller Shell Routes ───
      ShellRoute(
        navigatorKey: _sellerShellKey,
        builder: (context, state, child) => SellerShell(child: child),
        routes: [
          GoRoute(
            path: RoutePaths.sellerDashboard,
            name: RouteNames.sellerDashboard,
            builder: (context, state) => const SellerDashboardScreen(),
          ),
          GoRoute(
            path: RoutePaths.sellerProducts,
            name: RouteNames.sellerProducts,
            builder: (context, state) => const ProductManagementScreen(),
          ),
          GoRoute(
            path: RoutePaths.sellerOrders,
            name: RouteNames.sellerOrders,
            builder: (context, state) => const SellerOrdersScreen(),
          ),
          GoRoute(
            path: RoutePaths.sellerVideos,
            name: RouteNames.sellerVideos,
            builder: (context, state) => const VideoManagementScreen(),
          ),
          GoRoute(
            path: RoutePaths.sellerSettings,
            name: RouteNames.sellerSettings,
            builder: (context, state) => const ShopSettingsScreen(),
          ),
        ],
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerAddEditProduct,
        name: RouteNames.sellerAddEditProduct,
        builder: (context, state) => const AddEditProductScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerAddProduct,
        name: RouteNames.sellerAddProduct,
        builder: (context, state) => const AddEditProductScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerEditProduct,
        name: RouteNames.sellerEditProduct,
        builder: (context, state) =>
            AddEditProductScreen(productId: state.pathParameters['id']),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerUploadVideo,
        name: RouteNames.sellerUploadVideo,
        builder: (context, state) => const UploadVideoScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerPromotions,
        name: RouteNames.sellerPromotions,
        builder: (context, state) => const SellerPromotionsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerAnalytics,
        name: RouteNames.sellerAnalytics,
        builder: (context, state) => const SellerAnalyticsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerEarnings,
        name: RouteNames.sellerEarnings,
        builder: (context, state) => const SellerEarningsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerHelp,
        name: RouteNames.sellerHelp,
        builder: (context, state) => const SellerHelpScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerShopProfile,
        name: RouteNames.sellerShopProfile,
        builder: (context, state) => ShopProfileScreen(
          shopId: FirebaseAuth.instance.currentUser?.uid ?? '',
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerShopPreview,
        name: RouteNames.sellerShopPreview,
        builder: (context, state) => SellerShopPreviewScreen(
          shopId: FirebaseAuth.instance.currentUser?.uid ?? '',
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerInventory,
        name: RouteNames.sellerInventory,
        builder: (context, state) => const SellerInventoryScreen(),
      ),

      // ─── Admin Shell Routes ───
      ShellRoute(
        navigatorKey: _adminShellKey,
        builder: (context, state, child) => AdminShell(child: child),
        routes: [
          GoRoute(
            path: RoutePaths.adminDashboard,
            name: RouteNames.adminDashboard,
            builder: (context, state) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminVerifications,
            name: RouteNames.adminVerifications,
            builder: (context, state) => const AdminVerificationsScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminEntities,
            name: RouteNames.adminEntities,
            builder: (context, state) => const AdminEntitiesScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminComplaints,
            name: RouteNames.adminComplaints,
            builder: (context, state) => const AdminHelpDeskScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminPromotions,
            name: RouteNames.adminPromotions,
            builder: (context, state) => const AdminPromotionsScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminSettings,
            name: RouteNames.adminSettings,
            builder: (context, state) => const AdminSettingsScreen(),
          ),
        ],
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.adminProducts,
        name: RouteNames.adminProducts,
        builder: (context, state) => const AdminProductsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.adminOrders,
        name: RouteNames.adminOrders,
        builder: (context, state) => const AdminOrdersScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.adminVideos,
        name: RouteNames.adminVideos,
        builder: (context, state) => const AdminVideosScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.adminCategories,
        name: RouteNames.adminCategories,
        builder: (context, state) => const AdminCategoriesScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.adminNotifications,
        name: RouteNames.adminNotifications,
        builder: (context, state) => const AdminNotificationsScreen(),
      ),
      // Removed adminRoles route for deadline simplification
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.adminAuditLogs,
        name: RouteNames.adminAuditLogs,
        builder: (context, state) => const AdminAuditLogsScreen(),
      ),
      // The following routes have been consolidated or renamed.
      // AdminAuditLogsScreen, AdminHelpDeskScreen, AdminSystemScreen,
      // and AdminGroundVerificationScreen are currently either removed
      // or handled by adminComplaints, adminSettings, and adminVerifications.
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.adminSellers,
        name: RouteNames.adminSellers,
        builder: (context, state) =>
            const AdminEntitiesScreen(initialTabIndex: 1),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.adminUsers,
        name: RouteNames.adminUsers,
        builder: (context, state) =>
            const AdminEntitiesScreen(initialTabIndex: 0),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.adminRiders,
        name: RouteNames.adminRiders,
        builder: (context, state) =>
            const AdminEntitiesScreen(initialTabIndex: 2),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.adminAnalytics,
        name: RouteNames.adminAnalytics,
        builder: (context, state) => const AdminAnalyticsScreen(),
      ),
      // ─── Rider Shell Routes ───
      // Rider pending status: standalone, no shell/nav bar
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.riderPendingStatus,
        name: RouteNames.riderPendingStatus,
        builder: (context, state) => const RiderPendingScreen(),
      ),
      ShellRoute(
        navigatorKey: _riderShellKey,
        builder: (context, state, child) => RiderShell(child: child),
        routes: [
          GoRoute(
            path: RoutePaths.riderDashboard,
            name: RouteNames.riderDashboard,
            builder: (context, state) => const RiderDashboardScreen(),
          ),
          GoRoute(
            path: RoutePaths.riderAvailableOrders,
            name: RouteNames.riderAvailableOrders,
            builder: (context, state) => const AvailableOrdersScreen(),
          ),
          GoRoute(
            path: RoutePaths.riderDeliveryDetails,
            name: RouteNames.riderDeliveryDetails,
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return DeliveryDetailsScreen(orderId: id);
            },
          ),
          GoRoute(
            path: RoutePaths.riderActiveDelivery,
            name: RouteNames.riderActiveDelivery,
            builder: (context, state) => const ActiveDeliveryScreen(),
          ),
          GoRoute(
            path: RoutePaths.riderEarnings,
            name: RouteNames.riderEarnings,
            builder: (context, state) => const RiderEarningsScreen(),
          ),
          GoRoute(
            path: RoutePaths.riderProfile,
            name: RouteNames.riderProfile,
            builder: (context, state) => const RiderProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.riderSettings,
        name: RouteNames.riderSettings,
        builder: (context, state) => const RiderSettingsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.riderHelp,
        name: RouteNames.riderHelp,
        builder: (context, state) => const RiderHelpScreen(),
      ),

      // ─── Shared Routes (Accessible cross-role) ───
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.globalChatList,
        name: RouteNames.globalChatList,
        builder: (context, state) => const ChatListScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.globalChatThread,
        name: RouteNames.globalChatThread,
        builder: (context, state) {
          final threadId = state.pathParameters['threadId']!;
          return ChatThreadScreen(threadId: threadId);
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.globalNotifications,
        name: RouteNames.globalNotifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerNotifications,
        name: RouteNames.customerNotifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerNotifications,
        name: RouteNames.sellerNotifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.riderNotifications,
        name: RouteNames.riderNotifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerChat,
        name: RouteNames.customerChat,
        builder: (context, state) => const ChatListScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerChat,
        name: RouteNames.sellerChat,
        builder: (context, state) => const ChatListScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.riderChat,
        name: RouteNames.riderChat,
        builder: (context, state) => const ChatListScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.customerChatThread,
        name: RouteNames.customerChatThread,
        builder: (context, state) =>
            ChatThreadScreen(threadId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.sellerChatThread,
        name: RouteNames.sellerChatThread,
        builder: (context, state) =>
            ChatThreadScreen(threadId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: RoutePaths.riderChatThread,
        name: RouteNames.riderChatThread,
        builder: (context, state) =>
            ChatThreadScreen(threadId: state.pathParameters['id'] ?? ''),
      ),
    ],
  );
});
