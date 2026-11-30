import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/enums/user_role.dart';
import '../../../data/repositories/auth_repository.dart';
import '../widgets/delivery_address_modal.dart';
import '../../notifications/screens/notifications_screen.dart';
import 'package:chawa/app/theme/chawa_colors.dart';
import '../../../core/widgets/chawa_ambient_background.dart';
import '../../../core/widgets/chawa_glass_card.dart';
import '../../../app/theme/app_gradients.dart';

/// C19: Customer Profile Screen (Apple HIG Polished)
class CustomerProfileScreen extends ConsumerWidget {
  const CustomerProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    final isGuest = user == null || user.isAnonymous;
    final profileState = isGuest ? null : ref.watch(userProfileProvider);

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
                centerTitle: true,
                title: Text(
                  'Account',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    letterSpacing: -0.4,
                    color: context.colors.textPrimary,
                  ),
                ),
                actions: [
                  if (!isGuest)
                    IconButton(
                      icon: const Icon(Icons.settings_rounded, size: 22),
                      tooltip: 'Settings',
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        context.push(RoutePaths.customerSettings);
                      },
                    ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
        ),
      ),
      body: ChawaAmbientBackground(
        type: ChawaAmbientType.neutral,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: isGuest
                ? _buildGuestView(context)
                : profileState!.when(
                    data: (profile) =>
                        _buildProfileView(user, profile, context, ref),
                    loading: () => const Center(
                      child: CupertinoActivityIndicator(radius: 14),
                    ),
                    error: (err, _) =>
                        _buildProfileView(user, null, context, ref),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildGuestView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + kToolbarHeight + 40,
        bottom: MediaQuery.paddingOf(context).bottom + 32,
        left: AppSpacing.xl,
        right: AppSpacing.xl,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              size: 46,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Explore Chawa Mall',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Sign in to track orders, manage addresses, and connect directly with verified sellers.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.textSecondary,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 32),
          Container(
            width: double.infinity,
            height: 52,
            decoration: BoxDecoration(
              gradient: AppGradients.emeraldButton,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.go(RoutePaths.welcome);
                },
                child: const Center(
                  child: Text(
                    'Sign In or Register',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      letterSpacing: -0.3,
                      color: Colors.white,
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

  Widget _buildProfileView(
    User user,
    UserModel? profile,
    BuildContext context,
    WidgetRef ref,
  ) {
    final name = profile?.fullName.isNotEmpty == true
        ? profile!.fullName
        : (user.displayName ?? 'Customer User');
    final phone = profile?.phoneDisplay.isNotEmpty == true
        ? profile!.phoneDisplay
        : (user.phoneNumber ?? 'No Phone Associated');
    final rawEmail = profile?.realEmail?.isNotEmpty == true
        ? profile!.realEmail!
        : (profile?.authEmail.isNotEmpty == true
            ? profile!.authEmail
            : (user.email ?? ''));
    final email = rawEmail.endsWith('@users.chawa.invalid') ? '' : rawEmail;
    final roleName = profile?.role.name.toUpperCase() ?? 'CUSTOMER';
    final statusName = profile?.accountStatus.name.toUpperCase() ?? 'ACTIVE';
    final memberSince = profile != null
        ? '${profile.createdAt.day}/${profile.createdAt.month}/${profile.createdAt.year}'
        : 'Recent';

    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight + 16;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 24;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.only(
        top: topPadding,
        bottom: bottomPadding,
        left: AppSpacing.lg,
        right: AppSpacing.lg,
      ),
      children: [
        // Profile Summary Inset Card
        ChawaGlassCard(
          borderRadius: 18,
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'U',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 17,
                                  letterSpacing: -0.3,
                                  color: context.colors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                roleName,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          phone,
                          style: TextStyle(
                            color: context.colors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        if (email.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            email,
                            style: TextStyle(
                              color: context.colors.textTertiary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Divider(
                  height: 1,
                  thickness: 0.5,
                  color: context.colors.divider.withValues(alpha: 0.5),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 15,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Account Status: $statusName',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Member: $memberSince',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textTertiary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Apple Grouped Inset Menu
        ChawaGlassCard(
          borderRadius: 18,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _buildMenuItem(
                context,
                icon: Icons.play_circle_fill_rounded,
                iconBgColor: const Color(0xFFAF52DE), // Apple Purple
                title: 'Shoppable Video Reels',
                onTap: () => context.go(RoutePaths.customerVideoFeed),
              ),
              _buildHairlineDivider(context),
              _buildMenuItem(
                context,
                icon: Icons.shopping_bag_rounded,
                iconBgColor: const Color(0xFF007AFF), // Apple Blue
                title: 'My Orders',
                onTap: () => context.push(RoutePaths.customerOrderHistory),
              ),
              _buildHairlineDivider(context),
              _buildMenuItem(
                context,
                icon: Icons.notifications_rounded,
                iconBgColor: const Color(0xFFFF9500), // Apple Amber/Orange
                title: 'Notifications',
                trailing: ref.watch(unreadNotificationsCountProvider) > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${ref.watch(unreadNotificationsCountProvider)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    : null,
                onTap: () => context.push(RoutePaths.customerNotifications),
              ),
              _buildHairlineDivider(context),
              _buildMenuItem(
                context,
                icon: Icons.favorite_rounded,
                iconBgColor: const Color(0xFFFF2D55), // Apple Pink / Rose
                title: 'Saved & Wishlist',
                onTap: () => context.push(RoutePaths.customerWishlist),
              ),
              _buildHairlineDivider(context),
              _buildMenuItem(
                context,
                icon: Icons.location_on_rounded,
                iconBgColor: const Color(0xFF5856D6), // Apple Indigo
                title: 'Delivery Addresses',
                onTap: () => DeliveryAddressModal.showSelector(context, ref),
              ),
              _buildHairlineDivider(context),
              if (profile?.role == UserRole.seller) ...[
                _buildMenuItem(
                  context,
                  icon: Icons.storefront_rounded,
                  iconBgColor: const Color(0xFF34C759),
                  title: 'Switch to Seller Dashboard',
                  onTap: () => context.go(RoutePaths.sellerDashboard),
                ),
                _buildHairlineDivider(context),
              ] else if (profile?.role == UserRole.admin) ...[
                _buildMenuItem(
                  context,
                  icon: Icons.admin_panel_settings_rounded,
                  iconBgColor: const Color(0xFFFF3B30),
                  title: 'Switch to Admin Console',
                  onTap: () => context.go(RoutePaths.adminDashboard),
                ),
                _buildHairlineDivider(context),
              ] else if (profile?.role == UserRole.rider) ...[
                _buildMenuItem(
                  context,
                  icon: Icons.two_wheeler_rounded,
                  iconBgColor: const Color(0xFFFF9500),
                  title: 'Switch to Rider Dashboard',
                  onTap: () => context.go(RoutePaths.riderDashboard),
                ),
                _buildHairlineDivider(context),
              ] else ...[
                _buildMenuItem(
                  context,
                  icon: Icons.storefront_rounded,
                  iconBgColor: const Color(0xFF5856D6),
                  title: 'Become a Seller',
                  onTap: () => context.push(RoutePaths.registerSeller),
                ),
                _buildHairlineDivider(context),
              ],
              _buildMenuItem(
                context,
                icon: Icons.headset_mic_rounded,
                iconBgColor: const Color(0xFF34C759), // Apple Green
                title: 'Help & Support',
                onTap: () => context.push(RoutePaths.customerHelpSupport),
              ),
              _buildHairlineDivider(context),
              _buildMenuItem(
                context,
                icon: Icons.settings_rounded,
                iconBgColor: const Color(0xFF8E8E93), // Apple Gray
                title: 'Settings',
                onTap: () => context.push(RoutePaths.customerSettings),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Sign Out Grouped Inset Card
        ChawaGlassCard(
          borderRadius: 18,
          padding: EdgeInsets.zero,
          child: InkWell(
            onTap: () async {
              HapticFeedback.lightImpact();
              final confirm = await showCupertinoDialog<bool>(
                context: context,
                builder: (ctx) => CupertinoAlertDialog(
                  title: const Text('Sign Out'),
                  content: const Padding(
                    padding: EdgeInsets.only(top: 8.0),
                    child: Text('Are you sure you want to sign out of your account?'),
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
                await FirebaseAuth.instance.signOut();
                if (context.mounted) context.go(RoutePaths.welcome);
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.destructive.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      size: 16,
                      color: AppColors.destructive,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Sign Out',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.destructive,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required Color iconBgColor,
    required String title,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 17, color: Colors.white),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: context.colors.textPrimary,
                ),
              ),
            ),
            if (trailing != null) ...[
              trailing,
              const SizedBox(width: 6),
            ],
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: context.colors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHairlineDivider(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 0.5,
      indent: 62,
      color: context.colors.divider.withValues(alpha: 0.5),
    );
  }
}
