import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/widgets/chawa_skeleton.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/notification_model.dart';
import '../../../data/repositories/auth_repository.dart';

final notificationsProvider =
    StreamProvider.autoDispose<List<NotificationModel>>((ref) {
      final user = ref.watch(authRepositoryProvider).currentUser;

      if (user == null) {
        return Stream.value([]);
      }

      return FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('notifications')
          .snapshots()
          .map((snapshot) {
            final list = snapshot.docs
                .map(
                  (doc) => NotificationModel.fromMap(doc.data(), docId: doc.id),
                )
                .toList();
            list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return list;
          })
          .handleError((error) {
            return <NotificationModel>[];
          });
    });

final unreadNotificationsCountProvider = Provider.autoDispose<int>((ref) {
  final notifs = ref.watch(notificationsProvider).valueOrNull ?? [];
  return notifs.where((n) => !n.isRead).length;
});

/// C39: Notifications Screen
/// Apple HIG polished notification center with frosted blur header, squircle cards,
/// segmented filtering, hairline borders, and native Cupertino interactions.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  int _selectedSegment = 0; // 0: All, 1: Unread, 2: Orders

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markAllAsReadSilent();
    });
  }

  Future<void> _markAllAsReadSilent() async {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) {
      return;
    }

    try {
      final unread = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .get();

      if (unread.docs.isEmpty) {
        return;
      }
      if (mounted) {
        SoundService.playNotification(ref);
      }

      final batch = FirebaseFirestore.instance.batch();
      for (final doc in unread.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (_) {
      // Ignore silent background update failures
    }
  }

  Future<void> _confirmMarkAllAsRead() async {
    HapticFeedback.selectionClick();
    final confirm = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Mark All as Read?'),
        content: const Text(
          'All unread notifications will be marked as read.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Mark Read'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) {
      return;
    }

    await _markAllAsReadSilent();
    if (mounted) {
      ChawaSnackbar.show(
        context,
        message: 'All notifications marked as read',
      );
    }
  }

  Future<void> _confirmClearAll() async {
    HapticFeedback.mediumImpact();
    final confirm = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Clear All Notifications?'),
        content: const Text(
          'This will permanently delete all notifications from your notification center.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) {
      return;
    }

    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) {
      return;
    }

    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('notifications')
          .get();

      final batch = FirebaseFirestore.instance.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Notification center cleared',
        );
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Failed to clear notifications',
          type: SnackbarType.error,
        );
      }
    }
  }

  Future<void> _deleteNotification(String notifId) async {
    HapticFeedback.lightImpact();
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) {
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('notifications')
          .doc(notifId)
          .delete();
    } catch (_) {}
  }

  (IconData, Color, String) _getTypeMetadata(String type, BuildContext context) {
    switch (type) {
      case 'order_update':
        return (Icons.local_shipping_rounded, const Color(0xFF007AFF), 'ORDER');
      case 'new_message':
        return (Icons.chat_bubble_rounded, const Color(0xFF5856D6), 'CHAT');
      case 'promotion':
      case 'promo':
        return (Icons.local_offer_rounded, const Color(0xFFFF9500), 'PROMO');
      case 'new_product':
        return (Icons.shopping_bag_rounded, const Color(0xFF34C759), 'PRODUCT');
      case 'new_video':
        return (Icons.play_circle_fill_rounded, const Color(0xFFFF2D55), 'VIDEO');
      case 'dispute':
        return (Icons.warning_rounded, const Color(0xFFFF3B30), 'SECURITY');
      default:
        return (Icons.notifications_active_rounded, AppColors.primary, 'SYSTEM');
    }
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final difference = now.difference(dt);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return DateFormat.jm().format(dt);
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat.MMMd().format(dt);
    }
  }

  Future<void> _onNotificationTap(NotificationModel notif) async {
    HapticFeedback.selectionClick();
    final user = ref.read(authRepositoryProvider).currentUser;

    if (user != null &&
        !notif.isRead &&
        !notif.id.startsWith('welcome_') &&
        !notif.id.startsWith('promo_') &&
        !notif.id.startsWith('guest_')) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('notifications')
          .doc(notif.id)
          .update({'isRead': true})
          .ignore();
    }

    if (notif.deepLink != null && notif.deepLink!.isNotEmpty) {
      final link = notif.deepLink!;
      const shellRoutes = {
        RoutePaths.customerHome,
        RoutePaths.customerSearch,
        RoutePaths.customerVideoFeed,
        RoutePaths.customerCart,
        RoutePaths.customerProfile,
        RoutePaths.customerProductList,
        RoutePaths.customerVerifiedShops,
        RoutePaths.customerCategories,
        RoutePaths.customerSearchResults,
        RoutePaths.sellerDashboard,
        RoutePaths.sellerProducts,
        RoutePaths.sellerOrders,
        RoutePaths.sellerInventory,
        RoutePaths.sellerSettings,
        RoutePaths.riderDashboard,
        RoutePaths.riderAvailableOrders,
        RoutePaths.riderActiveDelivery,
        RoutePaths.riderEarnings,
        RoutePaths.riderProfile,
        RoutePaths.adminDashboard,
        RoutePaths.adminVerifications,
        RoutePaths.adminComplaints,
        RoutePaths.adminSettings,
      };
      if (shellRoutes.contains(link)) {
        context.go(link);
      } else {
        context.push(link);
      }
    } else {
      showCupertinoDialog(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(notif.title),
          content: Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(notif.body),
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final notificationsState = ref.watch(notificationsProvider);

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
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
              final uriPath = GoRouterState.of(context).uri.toString();
              if (uriPath.startsWith('/seller')) {
                context.go(RoutePaths.sellerDashboard);
              } else if (uriPath.startsWith('/rider')) {
                context.go(RoutePaths.riderDashboard);
              } else if (uriPath.startsWith('/admin')) {
                context.go(RoutePaths.adminDashboard);
              } else {
                context.go(RoutePaths.customerHome);
              }
            }
          },
        ),
        title: Text(
          'Notifications',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
            letterSpacing: -0.4,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.done_all_rounded,
              color: AppColors.primary,
              size: 22,
            ),
            tooltip: 'Mark all as read',
            onPressed: _confirmMarkAllAsRead,
          ),
          IconButton(
            icon: Icon(
              Icons.clear_all_rounded,
              color: context.colors.textSecondary,
              size: 22,
            ),
            tooltip: 'Clear all',
            onPressed: _confirmClearAll,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: notificationsState.when(
              data: (notifications) {
                final unreadList =
                    notifications.where((n) => !n.isRead).toList();
                final ordersList = notifications
                    .where((n) => n.type == 'order_update')
                    .toList();

                final filteredList = switch (_selectedSegment) {
                  1 => unreadList,
                  2 => ordersList,
                  _ => notifications,
                };

                return Column(
                  children: [
                    // Cupertino Segmented Filter Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: CupertinoSlidingSegmentedControl<int>(
                          groupValue: _selectedSegment,
                          backgroundColor: context.colors.surfaceVariant
                              .withValues(alpha: 0.6),
                          thumbColor: context.colors.surface,
                          children: {
                            0: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'All (${notifications.length})',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: _selectedSegment == 0
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: _selectedSegment == 0
                                      ? context.colors.textPrimary
                                      : context.colors.textSecondary,
                                ),
                              ),
                            ),
                            1: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'Unread (${unreadList.length})',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: _selectedSegment == 1
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: _selectedSegment == 1
                                      ? context.colors.textPrimary
                                      : context.colors.textSecondary,
                                ),
                              ),
                            ),
                            2: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'Orders (${ordersList.length})',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: _selectedSegment == 2
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: _selectedSegment == 2
                                      ? context.colors.textPrimary
                                      : context.colors.textSecondary,
                                ),
                              ),
                            ),
                          },
                          onValueChanged: (val) {
                            if (val != null) {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedSegment = val);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Notifications List or Empty State
                    Expanded(
                      child: filteredList.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      color: context.colors.surfaceVariant
                                          .withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: context.colors.border
                                            .withValues(alpha: 0.5),
                                        width: 0.5,
                                      ),
                                    ),
                                    child: Icon(
                                      _selectedSegment == 1
                                          ? Icons.mark_email_read_rounded
                                          : Icons.notifications_none_rounded,
                                      size: 32,
                                      color: context.colors.textTertiary,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    _selectedSegment == 1
                                        ? 'No unread notifications'
                                        : 'All caught up',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.3,
                                      color: context.colors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _selectedSegment == 1
                                        ? 'You have reviewed all your updates.'
                                        : 'New alerts and order updates will appear here.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: context.colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                                vertical: AppSpacing.sm,
                              ),
                              itemCount: filteredList.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final notif = filteredList[index];
                                final (typeIcon, typeColor, typeLabel) =
                                    _getTypeMetadata(notif.type, context);
                                final timeString =
                                    _formatTimestamp(notif.createdAt);

                                return Dismissible(
                                  key: Key(notif.id),
                                  direction: DismissDirection.endToStart,
                                  onDismissed: (_) =>
                                      _deleteNotification(notif.id),
                                  background: Container(
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 20),
                                    decoration: BoxDecoration(
                                      color: AppColors.destructive,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: notif.isRead
                                          ? context.colors.surface
                                          : context.colors.primarySurface
                                              .withValues(alpha: 0.35),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: notif.isRead
                                            ? context.colors.border
                                                .withValues(alpha: 0.5)
                                            : AppColors.primary
                                                .withValues(alpha: 0.3),
                                        width: 0.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.02,
                                          ),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius:
                                            BorderRadius.circular(16),
                                        onTap: () =>
                                            _onNotificationTap(notif),
                                        child: Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              // Squircle Type Icon
                                              Container(
                                                width: 44,
                                                height: 44,
                                                decoration: BoxDecoration(
                                                  color: typeColor.withValues(
                                                    alpha: 0.12,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: typeColor.withValues(
                                                      alpha: 0.25,
                                                    ),
                                                    width: 0.5,
                                                  ),
                                                ),
                                                child: Icon(
                                                  typeIcon,
                                                  color: typeColor,
                                                  size: 22,
                                                ),
                                              ),
                                              const SizedBox(width: 12),

                                              // Content
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    // Header Row: Type pill + Time + Unread dot
                                                    Row(
                                                      children: [
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                            horizontal: 7,
                                                            vertical: 2,
                                                          ),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: typeColor
                                                                .withValues(
                                                              alpha: 0.12,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                      6,
                                                                    ),
                                                          ),
                                                          child: Text(
                                                            typeLabel,
                                                            style: TextStyle(
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              color: typeColor,
                                                              letterSpacing:
                                                                  0.4,
                                                            ),
                                                          ),
                                                        ),
                                                        const Spacer(),
                                                        Text(
                                                          timeString,
                                                          style: TextStyle(
                                                            color: context
                                                                .colors
                                                                .textTertiary,
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                        if (!notif.isRead) ...[
                                                          const SizedBox(
                                                            width: 6,
                                                          ),
                                                          Container(
                                                            width: 8,
                                                            height: 8,
                                                            decoration:
                                                                const BoxDecoration(
                                                              color: AppColors
                                                                  .primary,
                                                              shape: BoxShape
                                                                  .circle,
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                    const SizedBox(height: 6),

                                                    // Title
                                                    Text(
                                                      notif.title,
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        fontWeight: notif.isRead
                                                            ? FontWeight.w600
                                                            : FontWeight.w700,
                                                        color: context.colors
                                                            .textPrimary,
                                                        letterSpacing: -0.2,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),

                                                    // Body
                                                    Text(
                                                      notif.body,
                                                      maxLines: 3,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        color: context.colors
                                                            .textSecondary,
                                                        height: 1.35,
                                                      ),
                                                    ),

                                                    // Action hint if deepLink exists
                                                    if (notif.deepLink !=
                                                            null &&
                                                        notif.deepLink!
                                                            .isNotEmpty) ...[
                                                      const SizedBox(height: 8),
                                                      Row(
                                                        children: [
                                                          Text(
                                                            'View details',
                                                            style: TextStyle(
                                                              fontSize: 12,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color:
                                                                  AppColors
                                                                      .primary,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 4,
                                                          ),
                                                          Icon(
                                                            Icons
                                                                .arrow_forward_ios_rounded,
                                                            size: 10,
                                                            color: AppColors
                                                                .primary,
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
              loading: () => ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: 5,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, _) => const ChawaSkeleton(
                  width: double.infinity,
                  height: 82,
                  borderRadius: 16,
                ),
              ),
              error: (err, stack) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.destructive,
                      size: 40,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Failed to load notifications',
                      style: TextStyle(
                        color: context.colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
