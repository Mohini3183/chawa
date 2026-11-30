import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/providers/locale_provider.dart';
import '../../../app/theme/theme_provider.dart';
import '../../../core/services/sound_service.dart';
import '../../../data/repositories/auth_repository.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C26: Customer Settings Screen (Apple HIG Polished)
/// Features: Notification toggles, account security (real password change),
/// clear cache, and real soft delete account per Rule 2 (30-day soft delete purge).
class CustomerSettingsScreen extends ConsumerStatefulWidget {
  const CustomerSettingsScreen({super.key});

  @override
  ConsumerState<CustomerSettingsScreen> createState() =>
      _CustomerSettingsScreenState();
}

class _CustomerSettingsScreenState
    extends ConsumerState<CustomerSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight + 16;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 32;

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
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(RoutePaths.customerHome);
                    }
                  },
                ),
                title: Text(
                  'Settings',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    letterSpacing: -0.4,
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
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
              // App Appearance & Language
              Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 8),
                child: Text(
                  'APPEARANCE & LANGUAGE',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: context.colors.border.withValues(alpha: 0.6),
                    width: 0.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _buildThemeToggle(context, ref),
                    Divider(
                      height: 1,
                      thickness: 0.5,
                      indent: 16,
                      endIndent: 16,
                      color: context.colors.divider.withValues(alpha: 0.5),
                    ),
                    _buildAccentColorSelector(context, ref),
                    Divider(
                      height: 1,
                      thickness: 0.5,
                      indent: 16,
                      endIndent: 16,
                      color: context.colors.divider.withValues(alpha: 0.5),
                    ),
                    _buildSoundEffectsToggle(context, ref),
                    Divider(
                      height: 1,
                      thickness: 0.5,
                      indent: 16,
                      endIndent: 16,
                      color: context.colors.divider.withValues(alpha: 0.5),
                    ),
                    _buildLanguageToggle(context, ref),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Account Security Section
              Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 8),
                child: Text(
                  'SECURITY',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: context.colors.border.withValues(alpha: 0.6),
                    width: 0.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.lock_outline_rounded,
                      size: 17,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text(
                    'Change Password',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Update your account login password',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: context.colors.textTertiary,
                    size: 20,
                  ),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _showChangePasswordModal();
                  },
                ),
              ),
              const SizedBox(height: 24),

              // Data & Storage Section
              Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 8),
                child: Text(
                  'STORAGE',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: context.colors.border.withValues(alpha: 0.6),
                    width: 0.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.cleaning_services_rounded,
                        color: AppColors.accentDark,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Clear App Cache',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: context.colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Free up device storage by clearing cached images.',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        _clearCache();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.colors.textPrimary,
                        side: BorderSide(
                          color: context.colors.border.withValues(alpha: 0.6),
                          width: 0.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        minimumSize: const Size(60, 34),
                      ),
                      child: const Text(
                        'Clear',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Account Actions
              Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 8),
                child: Text(
                  'ACCOUNT',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.destructive,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: context.colors.border.withValues(alpha: 0.6),
                    width: 0.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.destructive.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.delete_forever_rounded,
                      color: AppColors.destructive,
                      size: 17,
                    ),
                  ),
                  title: const Text(
                    'Delete Account',
                    style: TextStyle(
                      color: AppColors.destructive,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    'Permanently remove your account, profile, and data.',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: context.colors.textTertiary,
                    size: 20,
                  ),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _showDeleteAccountModal();
                  },
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeToggle(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFF5856D6).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.palette_rounded,
                  size: 17,
                  color: Color(0xFF5856D6),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Theme Preference',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: context.colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<ThemeMode>(
              groupValue: themeMode,
              children: const {
                ThemeMode.system: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('System', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
                ThemeMode.light: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Light', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
                ThemeMode.dark: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Dark', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              },
              onValueChanged: (ThemeMode? value) {
                if (value != null) {
                  HapticFeedback.selectionClick();
                  ref.read(themeModeProvider.notifier).setTheme(value);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccentColorSelector(BuildContext context, WidgetRef ref) {
    final currentAccent = ref.watch(accentThemeProvider);
    final soundEnabled = ref.watch(soundEnabledProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: currentAccent.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.color_lens_rounded,
                  size: 17,
                  color: currentAccent.primary,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Accent Color',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: context.colors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: currentAccent.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  currentAccent.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: currentAccent.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: ChawaAccentTheme.values.map((accent) {
              final isSelected = accent == currentAccent;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      SoundService.playTap(ref, soundEnabled);
                      ref.read(accentThemeProvider.notifier).setAccent(accent);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? accent.primary.withValues(alpha: 0.14)
                            : context.colors.surfaceVariant.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? accent.primary
                              : context.colors.border.withValues(alpha: 0.4),
                          width: isSelected ? 1.5 : 0.5,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: accent.primary,
                              shape: BoxShape.circle,
                              boxShadow: [
                                if (isSelected)
                                  BoxShadow(
                                    color: accent.primary.withValues(alpha: 0.4),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                              ],
                            ),
                            child: isSelected
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            accent.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected
                                  ? accent.primary
                                  : context.colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSoundEffectsToggle(BuildContext context, WidgetRef ref) {
    final soundEnabled = ref.watch(soundEnabledProvider);
    final currentAccent = ref.watch(accentThemeProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: currentAccent.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              soundEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              size: 17,
              color: currentAccent.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'In-App Sound Effects',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: context.colors.textPrimary,
                  ),
                ),
                Text(
                  'Play pleasant sounds for bag, orders & rewards',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: soundEnabled,
            activeTrackColor: currentAccent.primary,
            onChanged: (val) {
              ref.read(soundEnabledProvider.notifier).setEnabled(val);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageToggle(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.watch(localeProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.translate_rounded,
                  size: 17,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Language / ভাষা',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: context.colors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  currentLocale.languageCode == 'bn'
                      ? 'বাংলা (BD)'
                      : 'English (EN)',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<String>(
              groupValue: currentLocale.languageCode,
              children: const {
                'en': Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('English', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
                'bn': Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('বাংলা', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              },
              onValueChanged: (String? newCode) {
                if (newCode != null) {
                  HapticFeedback.selectionClick();
                  ref.read(localeProvider.notifier).setLocale(Locale(newCode));
                  ChawaSnackbar.show(
                    context,
                    message: newCode == 'bn'
                        ? 'ভাষা সফলভাবে বাংলায় পরিবর্তন করা হয়েছে'
                        : 'Language switched to English successfully',
                    type: SnackbarType.success,
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordModal() {
    final oldPass = TextEditingController();
    final newPass = TextEditingController();
    bool isUpdating = false;

    showCupertinoDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => CupertinoAlertDialog(
          title: const Text('Change Password'),
          content: Padding(
            padding: const EdgeInsets.only(top: 14.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CupertinoTextField(
                  controller: oldPass,
                  obscureText: true,
                  placeholder: 'Current Password',
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: CupertinoColors.extraLightBackgroundGray,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 10),
                CupertinoTextField(
                  controller: newPass,
                  obscureText: true,
                  placeholder: 'New Password (min 6 chars)',
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: CupertinoColors.extraLightBackgroundGray,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                if (isUpdating) ...[
                  const SizedBox(height: 16),
                  const CupertinoActivityIndicator(),
                ],
              ],
            ),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: isUpdating ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: isUpdating
                  ? null
                  : () async {
                      if (oldPass.text.isEmpty) {
                        ChawaSnackbar.show(
                          context,
                          message: 'Please enter current password',
                        );
                        return;
                      }
                      if (newPass.text.length < 6) {
                        ChawaSnackbar.show(
                          context,
                          message: 'New password must be at least 6 characters',
                        );
                        return;
                      }
                      setDialogState(() => isUpdating = true);
                      final res = await ref
                          .read(authRepositoryProvider)
                          .updatePassword(
                            currentPassword: oldPass.text,
                            newPassword: newPass.text,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (res.isSuccess) {
                        if (context.mounted) {
                          ChawaSnackbar.show(
                            context,
                            message: 'Password updated successfully!',
                            type: SnackbarType.success,
                          );
                        }
                      } else {
                        if (context.mounted) {
                          ChawaSnackbar.show(
                            context,
                            message: res.error!,
                            type: SnackbarType.error,
                          );
                        }
                      }
                    },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  void _clearCache() {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Clear App Cache'),
        content: const Padding(
          padding: EdgeInsets.only(top: 8.0),
          child: Text(
            'Are you sure you want to clear temporary media and images from your device storage?',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await DefaultCacheManager().emptyCache();
              } catch (_) {}
              if (mounted && context.mounted) {
                ChawaSnackbar.show(
                  context,
                  message: 'App cache cleared successfully! 🧹',
                  type: SnackbarType.success,
                );
              }
            },
            child: const Text('Clear Cache'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountModal() {
    final passController = TextEditingController();
    bool isDeleting = false;

    showCupertinoDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => CupertinoAlertDialog(
          title: const Text('Delete Account?'),
          content: Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Per Chawa Rule 2, deleting your account initiates a 30-day soft delete period. During this time, your account is suspended and hidden. After 30 days, your personal data will be permanently purged.',
                  style: TextStyle(fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Enter password to confirm:',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 8),
                CupertinoTextField(
                  controller: passController,
                  obscureText: true,
                  placeholder: 'Password',
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: CupertinoColors.extraLightBackgroundGray,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                if (isDeleting) ...[
                  const SizedBox(height: 16),
                  const Center(
                    child: CupertinoActivityIndicator(),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: isDeleting ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: isDeleting
                  ? null
                  : () async {
                      if (passController.text.isEmpty) {
                        ChawaSnackbar.show(
                          context,
                          message: 'Please enter your password',
                        );
                        return;
                      }
                      setDialogState(() => isDeleting = true);
                      final res = await ref
                          .read(authRepositoryProvider)
                          .scheduleAccountDeletion(passController.text);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (res.isSuccess) {
                        if (context.mounted) {
                          ChawaSnackbar.show(
                            context,
                            message:
                                'Account scheduled for deletion (Rule 2 soft delete). You have been logged out.',
                            type: SnackbarType.warning,
                          );
                          context.go(RoutePaths.welcome);
                        }
                      } else {
                        if (context.mounted) {
                          ChawaSnackbar.show(
                            context,
                            message: res.error!,
                            type: SnackbarType.error,
                          );
                        }
                      }
                    },
              child: const Text('Confirm Delete'),
            ),
          ],
        ),
      ),
    );
  }
}
