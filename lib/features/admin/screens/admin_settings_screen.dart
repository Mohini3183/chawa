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
import '../../../app/theme/theme_provider.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/widgets/chawa_snackbar.dart';

/// C46: Admin Settings & Analytics Screen
/// Premium Dashboard for System configuration and analytics.
class AdminSettingsScreen extends ConsumerWidget {
  const AdminSettingsScreen({super.key});

  void _showRoleManagementDialog(BuildContext context) {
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: context.colors.border.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      'Role Management',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Manage platform administrators and access permissions.',
                      style: TextStyle(
                        color: context.colors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      decoration: BoxDecoration(
                        color: context.colors.surfaceVariant
                            .withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: context.colors.border.withValues(alpha: 0.5),
                          width: 0.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: context.colors.primarySurface,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.security_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                            ),
                            title: const Text(
                              'Super Admin Privileges',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: const Text(
                              'Full system access • All permissions',
                              style: TextStyle(fontSize: 12),
                            ),
                            trailing: CupertinoSwitch(
                              value: true,
                              activeTrackColor: AppColors.primary,
                              onChanged: (val) =>
                                  HapticFeedback.selectionClick(),
                            ),
                          ),
                          Divider(
                            height: 1,
                            thickness: 0.5,
                            indent: 56,
                            color: context.colors.border.withValues(alpha: 0.4),
                          ),
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: context.colors.primarySurface,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.manage_accounts_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                            ),
                            title: const Text(
                              'Moderator Access',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: const Text(
                              'Can approve shops and complaints',
                              style: TextStyle(fontSize: 12),
                            ),
                            trailing: CupertinoSwitch(
                              value: true,
                              activeTrackColor: AppColors.primary,
                              onChanged: (val) =>
                                  HapticFeedback.selectionClick(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Save Permissions',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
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

  void _showCommissionDialog(BuildContext context) {
    final controller = TextEditingController(text: '10.0');
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Platform Commission Rate'),
        content: Padding(
          padding: const EdgeInsets.only(top: 10.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Set the percentage fee taken from each completed order.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              CupertinoTextField(
                controller: controller,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                suffix: const Padding(
                  padding: EdgeInsets.only(right: 12.0),
                  child: Text(
                    '%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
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
            onPressed: () {
              Navigator.pop(ctx);
              HapticFeedback.mediumImpact();
              ChawaSnackbar.show(
                context,
                message: 'Commission rate updated to ${controller.text}%',
                type: SnackbarType.success,
              );
            },
            child: const Text('Update Rate'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          'System Settings',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
            letterSpacing: -0.4,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              children: [
                // Hero Telemetry Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: AppColors.brandGradient,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.insights_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Text(
                              'Platform Health',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _StatColumn(label: 'Active Users', value: '12.4K'),
                          _StatColumn(label: 'Total Shops', value: '842'),
                          _StatColumn(label: 'Daily Rev', value: '৳45K'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                Text(
                  'Configuration',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),

                _buildSettingsCard(
                  context,
                  icon: Icons.card_giftcard_rounded,
                  title: 'Promotions, Scratch Cards & Stories',
                  subtitle:
                      'Manage platform coupons, post-order Scratch Card rewards, and Home Story Highlights',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push(RoutePaths.adminPromotions);
                  },
                ),
                _buildSettingsCard(
                  context,
                  icon: Icons.monetization_on_rounded,
                  title: 'Commission Rates',
                  subtitle: 'Set platform fee percentages',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _showCommissionDialog(context);
                  },
                ),
                _buildSettingsCard(
                  context,
                  icon: Icons.admin_panel_settings_rounded,
                  title: 'Role & Staff Permissions',
                  subtitle: 'Manage administrative roles and privileges',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _showRoleManagementDialog(context);
                  },
                ),
                _buildSettingsCard(
                  context,
                  icon: Icons.history_rounded,
                  title: 'Platform Audit Logs',
                  subtitle: 'Review immutable administrative and system events',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push(RoutePaths.adminAuditLogs);
                  },
                ),
                const SizedBox(height: 20),

                Text(
                  'Moderation & Platform Tools',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                _buildSettingsCard(
                  context,
                  icon: Icons.inventory_2_rounded,
                  title: 'Product Moderation',
                  subtitle: 'Inspect, approve, or ban shop products',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push(RoutePaths.adminProducts);
                  },
                ),
                _buildSettingsCard(
                  context,
                  icon: Icons.receipt_long_rounded,
                  title: 'Order Oversight',
                  subtitle: 'Monitor platform orders and intervene in disputes',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push(RoutePaths.adminOrders);
                  },
                ),
                _buildSettingsCard(
                  context,
                  icon: Icons.gavel_rounded,
                  title: 'Dispute & Complaint Center',
                  subtitle:
                      'Review tickets, issue warnings, and approve refunds',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.go(RoutePaths.adminComplaints);
                  },
                ),
                const SizedBox(height: 20),
                Text(
                  'Appearance & Sound Preferences',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: context.colors.border.withValues(alpha: 0.5),
                      width: 0.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: CupertinoSlidingSegmentedControl<ThemeMode>(
                          groupValue: ref.watch(themeModeProvider),
                          children: const {
                            ThemeMode.system: Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text('System', style: TextStyle(fontSize: 13)),
                            ),
                            ThemeMode.light: Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text('Light', style: TextStyle(fontSize: 13)),
                            ),
                            ThemeMode.dark: Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text('Dark', style: TextStyle(fontSize: 13)),
                            ),
                          },
                          onValueChanged: (mode) {
                            if (mode != null) {
                              ref.read(themeModeProvider.notifier).setTheme(mode);
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: ChawaAccentTheme.values.map((accent) {
                          final isSelected =
                              ref.watch(accentThemeProvider) == accent;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  SoundService.playTap(ref);
                                  ref
                                      .read(accentThemeProvider.notifier)
                                      .setAccent(accent);
                                },
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? accent.primary.withValues(alpha: 0.14)
                                        : context.colors.surfaceVariant,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected
                                          ? accent.primary
                                          : Colors.transparent,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      CircleAvatar(
                                        radius: 9,
                                        backgroundColor: accent.primary,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        accent.label,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: context.colors.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        activeTrackColor: AppColors.primary,
                        title: Text(
                          'In-App Sound Effects & Haptics',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        value: ref.watch(soundEnabledProvider),
                        onChanged: (val) => ref
                            .read(soundEnabledProvider.notifier)
                            .setEnabled(val),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.colors.border.withValues(alpha: 0.5),
          width: 0.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.colors.primarySurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          letterSpacing: -0.2,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.colors.textTertiary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;

  const _StatColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
