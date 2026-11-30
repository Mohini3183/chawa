import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/enums/verification_status.dart';
import '../../../data/models/rider_profile_model.dart';
import '../../../data/models/seller_verification_model.dart';
import '../../../data/repositories/rider_repository.dart';
import '../../../data/repositories/seller_repository.dart';

final pendingSellersProvider =
    FutureProvider.autoDispose<List<SellerVerificationModel>>((ref) async {
  final repo = ref.read(sellerRepositoryProvider);
  final result = await repo.getPendingVerifications();
  if (result.isFailure) throw Exception(result.error);
  return result.value ?? [];
});

final pendingRidersProvider =
    FutureProvider.autoDispose<List<RiderProfileModel>>((ref) async {
  final repo = ref.read(riderRepositoryProvider);
  final result = await repo.getPendingRiders();
  if (result.isFailure) throw Exception(result.error);
  return result.value!.map((m) => RiderProfileModel.fromMap(m)).toList();
});

class AdminVerificationsScreen extends ConsumerWidget {
  final String? initialApplicationId;

  const AdminVerificationsScreen({super.key, this.initialApplicationId});

  Future<void> _updateSellerStatus(
    BuildContext context,
    WidgetRef ref,
    SellerVerificationModel application,
    VerificationStatus newStatus,
  ) async {
    final isApprove = newStatus == VerificationStatus.approved;
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(isApprove ? 'Approve Seller Shop' : 'Reject Verification'),
        content: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Text(
            isApprove
                ? 'Approve shop "${application.shopName}"? The seller will gain full access to product management and sales.'
                : 'Reject verification for "${application.shopName}"? The seller will be notified of the rejection.',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: !isApprove,
            isDefaultAction: isApprove,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isApprove ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    HapticFeedback.mediumImpact();
    try {
      final repo = ref.read(sellerRepositoryProvider);
      final res = await repo.reviewApplication(
        sellerUid: application.uid,
        newStatus: newStatus,
      );

      if (context.mounted) {
        if (res.isFailure) {
          ChawaSnackbar.show(
            context,
            message: 'Error: ${res.error}',
            type: SnackbarType.error,
          );
        } else {
          ChawaSnackbar.show(
            context,
            message: isApprove
                ? 'Seller "${application.shopName}" approved!'
                : 'Seller verification rejected',
            type: isApprove ? SnackbarType.success : SnackbarType.warning,
          );
          ref.invalidate(pendingSellersProvider);
        }
      }
    } catch (e) {
      if (context.mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Error: $e',
          type: SnackbarType.error,
        );
      }
    }
  }

  Future<void> _updateRiderStatus(
    BuildContext context,
    WidgetRef ref,
    RiderProfileModel application,
    String newStatus,
  ) async {
    final isApprove = newStatus == 'approved';
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(isApprove ? 'Approve Rider Account' : 'Reject Rider Application'),
        content: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Text(
            isApprove
                ? 'Approve rider "${application.fullName}"? The rider will be authorized to accept delivery orders.'
                : 'Reject rider application for "${application.fullName}"? The rider will be notified.',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: !isApprove,
            isDefaultAction: isApprove,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isApprove ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    HapticFeedback.mediumImpact();
    try {
      final repo = ref.read(riderRepositoryProvider);
      final res = await repo.reviewRiderApplication(
        uid: application.uid,
        newStatus: newStatus,
      );

      if (context.mounted) {
        if (res.isFailure) {
          ChawaSnackbar.show(
            context,
            message: 'Error: ${res.error}',
            type: SnackbarType.error,
          );
        } else {
          ChawaSnackbar.show(
            context,
            message: isApprove
                ? 'Rider "${application.fullName}" approved!'
                : 'Rider application rejected',
            type: isApprove ? SnackbarType.success : SnackbarType.warning,
          );
          ref.invalidate(pendingRidersProvider);
        }
      }
    } catch (e) {
      if (context.mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Error: $e',
          type: SnackbarType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          flexibleSpace: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                color: context.colors.surface.withValues(alpha: 0.85),
              ),
            ),
          ),
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: context.colors.textPrimary,
              size: 20,
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(RoutePaths.adminDashboard);
              }
            },
          ),
          title: Text(
            'Verification Center',
            style: TextStyle(
              color: context.colors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 17,
              letterSpacing: -0.4,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: context.colors.border.withValues(alpha: 0.5),
                    width: 0.5,
                  ),
                ),
              ),
              child: TabBar(
                labelColor: AppColors.primary,
                unselectedLabelColor: context.colors.textSecondary,
                indicatorColor: AppColors.primary,
                indicatorWeight: 2.5,
                indicatorSize: TabBarIndicatorSize.tab,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
                onTap: (index) => HapticFeedback.selectionClick(),
                tabs: const [
                  Tab(text: 'Sellers'),
                  Tab(text: 'Riders'),
                ],
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: TabBarView(
                children: [
                  _buildSellersTab(context, ref),
                  _buildRidersTab(context, ref),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSellersTab(BuildContext context, WidgetRef ref) {
    final pendingSellers = ref.watch(pendingSellersProvider);
    return pendingSellers.when(
      data: (sellers) {
        if (sellers.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: context.colors.surfaceVariant.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.verified_outlined,
                    size: 28,
                    color: context.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'No pending seller verifications',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          itemCount: sellers.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final app = sellers[index];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: context.colors.border.withValues(alpha: 0.5),
                  width: 0.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              app.shopName,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                letterSpacing: -0.2,
                                color: context.colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Seller UID: ${app.uid}',
                              style: TextStyle(
                                color: context.colors.textTertiary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color:
                          context.colors.surfaceVariant.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: context.colors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                app.shopAddress.isNotEmpty
                                    ? app.shopAddress
                                    : 'Address not provided',
                                style: TextStyle(
                                  color: context.colors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (app.nidNumber.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.badge_outlined,
                                size: 15,
                                color: context.colors.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'NID: ${app.nidNumber}',
                                style: TextStyle(
                                  color: context.colors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (app.nidFrontImageUrl.isNotEmpty || app.nidBackImageUrl.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (app.nidFrontImageUrl.isNotEmpty)
                          ActionChip(
                            avatar: const Icon(Icons.badge_rounded, size: 16),
                            label: const Text('View NID Front'),
                            backgroundColor: context.colors.surfaceVariant
                                .withValues(alpha: 0.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: context.colors.border
                                    .withValues(alpha: 0.4),
                                width: 0.5,
                              ),
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              _showImage(
                                context,
                                app.nidFrontImageUrl,
                                'Seller NID Front',
                              );
                            },
                          ),
                        if (app.nidBackImageUrl.isNotEmpty)
                          ActionChip(
                            avatar: const Icon(Icons.badge_rounded, size: 16),
                            label: const Text('View NID Back'),
                            backgroundColor: context.colors.surfaceVariant
                                .withValues(alpha: 0.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: context.colors.border
                                    .withValues(alpha: 0.4),
                                width: 0.5,
                              ),
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              _showImage(
                                context,
                                app.nidBackImageUrl,
                                'Seller NID Back',
                              );
                            },
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _updateSellerStatus(
                            context,
                            ref,
                            app,
                            VerificationStatus.rejected,
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.destructive,
                          side: BorderSide(
                            color: AppColors.destructive.withValues(alpha: 0.6),
                            width: 0.8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: const Text('Reject'),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _updateSellerStatus(
                            context,
                            ref,
                            app,
                            VerificationStatus.approved,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF34C759),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: const Text('Approve'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
      loading: () => const Center(
        child: CupertinoActivityIndicator(radius: 14),
      ),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            'Error: $e',
            style: const TextStyle(color: AppColors.destructive),
          ),
        ),
      ),
    );
  }

  Widget _buildRidersTab(BuildContext context, WidgetRef ref) {
    final pendingRiders = ref.watch(pendingRidersProvider);
    return pendingRiders.when(
      data: (riders) {
        if (riders.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: context.colors.surfaceVariant.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.two_wheeler_rounded,
                    size: 28,
                    color: context.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'No pending rider verifications',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          itemCount: riders.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final app = riders[index];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: context.colors.border.withValues(alpha: 0.5),
                  width: 0.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF30B0C7).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.delivery_dining_rounded,
                          color: Color(0xFF30B0C7),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              app.fullName,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                letterSpacing: -0.2,
                                color: context.colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Phone: ${PhoneUtils.formatDisplay(app.phone)}',
                              style: TextStyle(
                                color: context.colors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color:
                          context.colors.surfaceVariant.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.directions_bike_rounded,
                          size: 15,
                          color: context.colors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Vehicle: ${app.vehicleType}  •  Zone: ${app.workingZone}',
                            style: TextStyle(
                              color: context.colors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (app.nidFrontImageUrl.isNotEmpty)
                        ActionChip(
                          avatar: const Icon(Icons.badge_rounded, size: 16),
                          label: const Text('View NID Front'),
                          backgroundColor: context.colors.surfaceVariant
                              .withValues(alpha: 0.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color:
                                  context.colors.border.withValues(alpha: 0.4),
                              width: 0.5,
                            ),
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            _showImage(
                              context,
                              app.nidFrontImageUrl,
                              'NID Front',
                            );
                          },
                        ),
                      if (app.nidBackImageUrl.isNotEmpty)
                        ActionChip(
                          avatar: const Icon(Icons.badge_rounded, size: 16),
                          label: const Text('View NID Back'),
                          backgroundColor: context.colors.surfaceVariant
                              .withValues(alpha: 0.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color:
                                  context.colors.border.withValues(alpha: 0.4),
                              width: 0.5,
                            ),
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            _showImage(
                              context,
                              app.nidBackImageUrl,
                              'NID Back',
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _updateRiderStatus(context, ref, app, 'rejected');
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.destructive,
                          side: BorderSide(
                            color: AppColors.destructive.withValues(alpha: 0.6),
                            width: 0.8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: const Text('Reject'),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _updateRiderStatus(context, ref, app, 'approved');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF34C759),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: const Text('Approve'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
      loading: () => const Center(
        child: CupertinoActivityIndicator(radius: 14),
      ),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            'Error: $e',
            style: const TextStyle(color: AppColors.destructive),
          ),
        ),
      ),
    );
  }

  void _showImage(BuildContext context, String url, String title) {
    showDialog(
      context: context,
      builder: (context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 600),
          child: Container(
            margin: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: context.colors.border.withValues(alpha: 0.5),
                width: 0.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: context.colors.border.withValues(alpha: 0.5),
                          width: 0.5,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: context.colors.textSecondary,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AppImage(url, fit: BoxFit.contain),
                      ),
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
}
