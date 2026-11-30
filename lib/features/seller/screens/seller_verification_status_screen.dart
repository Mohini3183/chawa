import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/route_names.dart';
import '../../../data/models/enums/verification_status.dart';
import '../../../data/repositories/auth_repository.dart';
import '../providers/seller_providers.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C20: Seller Verification Status Screen (Polished to Apple HIG)
class SellerVerificationStatusScreen extends ConsumerWidget {
  const SellerVerificationStatusScreen({super.key});

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Sign Out'),
        content: const Padding(
          padding: EdgeInsets.only(top: 8.0),
          child: Text(
            'Are you sure you want to sign out of your seller account?',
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
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(authRepositoryProvider).logout();
              context.go(RoutePaths.welcome);
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusState = ref.watch(currentSellerVerificationProvider);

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
                'Application Status',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                  color: context.colors.textPrimary,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: 'Sign Out',
                  icon: Icon(
                    Icons.logout_rounded,
                    size: 20,
                    color: context.colors.textSecondary,
                  ),
                  onPressed: () => _confirmLogout(context, ref),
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
        child: statusState.when(
          data: (verification) {
            if (verification == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                context.go(RoutePaths.sellerVerification);
              });
              return const Center(
                child: CupertinoActivityIndicator(radius: 14),
              );
            }

            return _buildStatusContent(
              context,
              ref,
              verification.status,
              verification.rejectionReason,
            );
          },
          loading: () => const Center(
            child: CupertinoActivityIndicator(radius: 14),
          ),
          error: (err, stack) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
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
                    'Error: $err',
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textSecondary,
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

  Widget _buildStatusContent(
    BuildContext context,
    WidgetRef ref,
    VerificationStatus status,
    String? rejectionReason,
  ) {
    IconData icon;
    Color color;
    String title;
    String description;
    Widget? action;

    switch (status) {
      case VerificationStatus.submitted:
      case VerificationStatus.underReview:
        icon = Icons.hourglass_top_rounded;
        color = const Color(0xFFFF9500);
        title = 'Dossier Under Review';
        description =
            'Your shop verification dossier has been securely received and is being processed by our compliance team. Verification is usually completed within 1-2 business days.';
        action = SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: () => ref.invalidate(currentSellerVerificationProvider),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text(
              'Refresh Status',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              side: BorderSide(color: color.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        );
        break;
      case VerificationStatus.moreInfoRequired:
        icon = Icons.info_rounded;
        color = const Color(0xFF007AFF);
        title = 'More Details Required';
        description =
            'Our review team requires additional clarification or updated documents:\n\n"${rejectionReason ?? "Please check and update your application details."}"';
        action = SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => context.go(RoutePaths.sellerVerification),
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: const Text(
              'Update & Resubmit',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
        );
        break;
      case VerificationStatus.groundVerificationRequired:
      case VerificationStatus.groundVerificationScheduled:
        icon = Icons.location_on_rounded;
        color = const Color(0xFF5856D6);
        title = 'Ground Verification Scheduled';
        description =
            'Our physical operations team will visit your physical shop address to verify location and inventory setup. Please ensure your premises are open and accessible during business hours.';
        action = SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: () => ref.invalidate(currentSellerVerificationProvider),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text(
              'Refresh Status',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              side: BorderSide(color: color.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        );
        break;
      case VerificationStatus.groundVerificationCompleted:
        icon = Icons.fact_check_rounded;
        color = const Color(0xFF34C759);
        title = 'Ground Audit Complete';
        description =
            'The physical inspection of your store has concluded successfully! Our administrative team is finalizing your verified badge.';
        action = SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: () => ref.invalidate(currentSellerVerificationProvider),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text(
              'Refresh Status',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              side: BorderSide(color: color.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        );
        break;
      case VerificationStatus.approved:
        icon = Icons.check_circle_rounded;
        color = const Color(0xFF34C759);
        title = 'Shop Verified & Approved!';
        description =
            'Congratulations! Your merchant account is officially verified. You can now access your seller dashboard, manage inventory, and receive customer orders.';
        action = SizedBox(
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF34C759),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => context.go(RoutePaths.sellerDashboard),
            child: const Text(
              'Enter Seller Dashboard',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
        );
        break;
      case VerificationStatus.rejected:
        icon = Icons.cancel_rounded;
        color = AppColors.destructive;
        title = 'Application Not Approved';
        description =
            'Your verification dossier could not be verified by compliance:\n\n"${rejectionReason ?? "Application does not meet platform quality or location guidelines."}"\n\nYou may amend your documents and re-apply.';
        action = SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => context.go(RoutePaths.sellerVerification),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text(
              'Amend & Resubmit',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
        );
        break;
      default:
        icon = Icons.hourglass_top_rounded;
        color = const Color(0xFFFF9500);
        title = 'Application Under Review';
        description = 'Your application is currently being evaluated.';
        action = SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: () => ref.invalidate(currentSellerVerificationProvider),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text(
              'Refresh Status',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              side: BorderSide(color: color.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        );
        break;
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xl,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 16),
              // Squircle Hero Badge
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: color.withValues(alpha: 0.25),
                    width: 0.5,
                  ),
                ),
                child: Icon(icon, size: 48, color: color),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: context.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: context.colors.border.withValues(alpha: 0.5),
                    width: 0.5,
                  ),
                ),
                child: Text(
                  description,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 36),
              SizedBox(width: double.infinity, child: action),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
