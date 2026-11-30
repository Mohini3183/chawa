import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/constants/firestore_paths.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/enums/account_status.dart';
import '../../../data/models/enums/user_role.dart';
import '../../../data/models/user_model.dart';

final adminEntitiesProvider = FutureProvider.family
    .autoDispose<List<UserModel>, UserRole>((ref, role) async {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: role.name)
          .get();

      return snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), docId: doc.id))
          .toList();
    });

/// A4, A5, A6: Admin Entities Screen
/// Tabbed view for managing platform users with live suspend/restore actions, warning notifications, and audit logging.
class AdminEntitiesScreen extends ConsumerStatefulWidget {
  final int initialTabIndex;

  const AdminEntitiesScreen({super.key, this.initialTabIndex = 0});

  @override
  ConsumerState<AdminEntitiesScreen> createState() =>
      _AdminEntitiesScreenState();
}

class _AdminEntitiesScreenState extends ConsumerState<AdminEntitiesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      initialIndex: widget.initialTabIndex,
      vsync: this,
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
          'Entity & Account Management',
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
              controller: _tabController,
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
              onTap: (index) {
                HapticFeedback.selectionClick();
              },
              tabs: const [
                Tab(text: 'Customers'),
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
              controller: _tabController,
              children: const [
                _EntityList(role: UserRole.customer),
                _EntityList(role: UserRole.seller),
                _EntityList(role: UserRole.rider),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EntityList extends ConsumerWidget {
  final UserRole role;

  const _EntityList({required this.role});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entities = ref.watch(adminEntitiesProvider(role));

    return entities.when(
      data: (users) {
        if (users.isEmpty) {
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
                    Icons.people_outline_rounded,
                    size: 28,
                    color: context.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'No ${role.name}s found.',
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
          itemCount: users.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final user = users[index];
            final isActive = user.accountStatus == AccountStatus.active;

            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  HapticFeedback.selectionClick();
                  _showEntityModal(context, ref, user);
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: context.colors.border.withValues(alpha: 0.5),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Squircle Avatar
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isActive
                              ? context.colors.primarySurface
                              : Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          user.fullName.isNotEmpty
                              ? user.fullName[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: isActive ? AppColors.primary : Colors.red,
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // User Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                letterSpacing: -0.2,
                                color: context.colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.phoneDisplay,
                              style: TextStyle(
                                fontSize: 13,
                                color: context.colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Account Status Capsule
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? const Color(0xFF34C759).withValues(alpha: 0.15)
                              : AppColors.destructive.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          user.accountStatus.name.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                            color: isActive
                                ? const Color(0xFF34C759)
                                : AppColors.destructive,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: context.colors.textTertiary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(
        child: CupertinoActivityIndicator(radius: 14),
      ),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            'Error: $err',
            style: const TextStyle(color: AppColors.destructive),
          ),
        ),
      ),
    );
  }

  void _showEntityModal(BuildContext context, WidgetRef ref, UserModel user) {
    final isActive = user.accountStatus == AccountStatus.active;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Container(
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Sheet Handle
                    Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: context.colors.border.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),

                    // Avatar Squircle
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: isActive
                            ? context.colors.primarySurface
                            : Colors.red.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        user.fullName.isNotEmpty
                            ? user.fullName[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: isActive ? AppColors.primary : Colors.red,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      user.fullName,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.phoneDisplay,
                      style: TextStyle(
                        fontSize: 14,
                        color: context.colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'UID: ${user.uid}',
                      style: TextStyle(
                        fontSize: 11,
                        color: context.colors.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? const Color(0xFF34C759).withValues(alpha: 0.12)
                            : Colors.red.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Role: ${user.role.name.toUpperCase()}  •  Status: ${user.accountStatus.name.toUpperCase()}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isActive
                              ? const Color(0xFF34C759)
                              : Colors.red.shade800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Divider(
                      height: 1,
                      thickness: 0.5,
                      color: context.colors.border.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              Navigator.pop(ctx);
                              _showSendWarningDialog(context, user);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: context.colors.textPrimary,
                              side: BorderSide(
                                color:
                                    context.colors.border.withValues(alpha: 0.6),
                                width: 0.8,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.mail_outline_rounded, size: 18),
                            label: const Text(
                              'Send Warning',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              Navigator.pop(ctx);
                              _showSuspendRestoreDialog(
                                  context, ref, user, isActive);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isActive
                                  ? AppColors.destructive
                                  : const Color(0xFF34C759),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Icon(
                              isActive
                                  ? Icons.block_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 18,
                            ),
                            label: Text(
                              isActive ? 'Suspend' : 'Restore',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showSendWarningDialog(BuildContext context, UserModel user) {
    final titleController = TextEditingController(
      text: 'Official Administrative Warning',
    );
    final messageController = TextEditingController(
      text:
          'Please adhere to platform terms and conditions. Further violations may result in account suspension.',
    );

    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text('Send Warning to ${user.fullName}'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CupertinoTextField(
                controller: titleController,
                placeholder: 'Warning Title',
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: CupertinoColors.extraLightBackgroundGray,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 10),
              CupertinoTextField(
                controller: messageController,
                placeholder: 'Warning Message / Details',
                maxLines: 3,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: CupertinoColors.extraLightBackgroundGray,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () async {
              if (titleController.text.trim().isEmpty ||
                  messageController.text.trim().isEmpty) {
                ChawaSnackbar.show(
                  context,
                  message: 'Please enter both title and message.',
                  type: SnackbarType.error,
                );
                return;
              }
              Navigator.pop(ctx);
              HapticFeedback.mediumImpact();
              try {
                // Write real notification to user's notifications subcollection
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .collection('notifications')
                    .add({
                      'userId': user.uid,
                      'title': titleController.text.trim(),
                      'body': messageController.text.trim(),
                      'type': 'dispute',
                      'isRead': false,
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                // Write audit log
                await FirebaseFirestore.instance
                    .collection(FirestorePaths.auditLogs)
                    .add({
                      'action': 'user_warning_sent',
                      'targetId': user.uid,
                      'targetType': 'user',
                      'adminNote':
                          'Warning sent: "${titleController.text.trim()}": ${messageController.text.trim()}',
                      'adminId':
                          FirebaseAuth.instance.currentUser?.uid ?? 'admin',
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                if (context.mounted) {
                  ChawaSnackbar.show(
                    context,
                    message:
                        'Warning sent to ${user.fullName} with audit logging!',
                    type: SnackbarType.success,
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ChawaSnackbar.show(
                    context,
                    message: 'Failed to send warning: $e',
                    type: SnackbarType.error,
                  );
                }
              }
            },
            child: const Text('Send Warning'),
          ),
        ],
      ),
    );
  }

  void _showSuspendRestoreDialog(
    BuildContext context,
    WidgetRef ref,
    UserModel user,
    bool isActive,
  ) {
    final reasonController = TextEditingController();

    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(
          '${isActive ? 'Suspend' : 'Restore'} Account: ${user.fullName}',
        ),
        content: Padding(
          padding: const EdgeInsets.only(top: 10.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isActive
                    ? 'Suspending this account will immediately revoke access and prevent login. Please document the reason for audit logs.'
                    : 'Restoring this account will re-enable access and allow login. Please document the reason for audit logs.',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              CupertinoTextField(
                controller: reasonController,
                maxLines: 2,
                placeholder:
                    'Reason for ${isActive ? 'suspension' : 'restoration'} (Required)',
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: CupertinoColors.extraLightBackgroundGray,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: isActive,
            isDefaultAction: !isActive,
            onPressed: () async {
              if (reasonController.text.trim().isEmpty) {
                ChawaSnackbar.show(
                  context,
                  message: 'Reason is required for audit logging.',
                  type: SnackbarType.error,
                );
                return;
              }
              Navigator.pop(ctx);
              HapticFeedback.mediumImpact();
              final newStatus = isActive ? 'suspended' : 'active';
              try {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .update({
                      'accountStatus': newStatus,
                      'statusReason': reasonController.text.trim(),
                      'statusUpdatedAt': FieldValue.serverTimestamp(),
                    });

                if (user.role == UserRole.seller) {
                  try {
                    await FirebaseFirestore.instance
                        .collection('shops')
                        .doc(user.uid)
                        .update({
                          'status': isActive ? 'suspended' : 'approved',
                          'isVisible': !isActive,
                          'updatedAt': FieldValue.serverTimestamp(),
                        });
                  } catch (_) {}
                }

                // Write audit log
                await FirebaseFirestore.instance
                    .collection(FirestorePaths.auditLogs)
                    .add({
                      'action': isActive
                          ? 'user_account_suspended'
                          : 'user_account_restored',
                      'targetId': user.uid,
                      'targetType': 'user',
                      'adminNote': reasonController.text.trim(),
                      'adminId':
                          FirebaseAuth.instance.currentUser?.uid ?? 'admin',
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                ref.invalidate(adminEntitiesProvider(role));
                if (context.mounted) {
                  ChawaSnackbar.show(
                    context,
                    message:
                        'Account ${user.fullName} status updated to: $newStatus (Audit logged)',
                    type:
                        isActive ? SnackbarType.warning : SnackbarType.success,
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ChawaSnackbar.show(
                    context,
                    message: 'Failed to update status: $e',
                    type: SnackbarType.error,
                  );
                }
              }
            },
            child: Text(
              isActive ? 'Suspend' : 'Restore',
              style: TextStyle(
                color: isActive ? CupertinoColors.destructiveRed : const Color(0xFF34C759),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
