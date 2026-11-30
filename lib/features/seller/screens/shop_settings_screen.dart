import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/chawa_text_field.dart';
import '../../../core/services/media_service.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../customer/providers/shop_profile_provider.dart';
import '../providers/seller_management_providers.dart';
import '../../../app/theme/theme_provider.dart';
import '../../../core/services/sound_service.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C24: Shop Settings Screen (Polished to Apple HIG)
/// Allows the seller to update their bio, cover, and profile image with real Supabase Storage uploads.
class ShopSettingsScreen extends ConsumerStatefulWidget {
  const ShopSettingsScreen({super.key});

  @override
  ConsumerState<ShopSettingsScreen> createState() => _ShopSettingsScreenState();
}

class _ShopSettingsScreenState extends ConsumerState<ShopSettingsScreen> {
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  bool _isSaving = false;
  XFile? _newCoverFile;
  Uint8List? _newCoverBytes;
  XFile? _newLogoFile;
  Uint8List? _newLogoBytes;

  @override
  void dispose() {
    _bioController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isCover) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        if (isCover) {
          _newCoverFile = picked;
          _newCoverBytes = bytes;
        } else {
          _newLogoFile = picked;
          _newLogoBytes = bytes;
        }
      });
    }
  }

  Future<void> _saveSettings(String shopId, ShopModel currentShop) async {
    setState(() => _isSaving = true);

    try {
      String? coverUrl = currentShop.coverUrl;
      String? logoUrl = currentShop.logoUrl;

      if (_newCoverFile != null && _newCoverBytes != null) {
        final res = await ref
            .read(mediaServiceProvider)
            .uploadBytes(
              _newCoverBytes!,
              filename: _newCoverFile!.name,
              folder: 'shop_banners',
            );
        if (res.isSuccess) {
          coverUrl = res.value!.secureUrl;
        } else {
          throw Exception('Cover photo upload failed: ${res.error}');
        }
      }
      if (_newLogoFile != null && _newLogoBytes != null) {
        final res = await ref
            .read(mediaServiceProvider)
            .uploadBytes(
              _newLogoBytes!,
              filename: _newLogoFile!.name,
              folder: 'shop_logos',
            );
        if (res.isSuccess) {
          logoUrl = res.value!.secureUrl;
        } else {
          throw Exception('Logo upload failed: ${res.error}');
        }
      }

      final data = {
        'description': _bioController.text.trim(),
        'address': {
          ...currentShop.address,
          'street': _addressController.text.trim(),
          'fullAddress': _addressController.text.trim(),
        },
        ...?coverUrl != null ? {'coverUrl': coverUrl} : null,
        ...?logoUrl != null ? {'logoUrl': logoUrl} : null,
      };

      final repo = ref.read(shopRepositoryProvider);
      final result = await repo.updateShop(shopId, data);

      if (result.isSuccess) {
        ref.invalidate(shopProfileProvider(shopId));
        if (mounted) {
          ChawaSnackbar.show(
            context,
            message: 'Shop settings saved successfully!',
            type: SnackbarType.success,
          );
        }
      } else {
        throw Exception(result.error);
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Failed to update shop: $e',
          type: SnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shopIdAsync = ref.watch(currentShopIdProvider);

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
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 20,
                  color: context.colors.textPrimary,
                ),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(RoutePaths.sellerDashboard);
                  }
                },
              ),
              title: Text(
                'Shop Settings',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                  color: context.colors.textPrimary,
                ),
              ),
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
        child: shopIdAsync.when(
          loading: () => const Center(
            child: CupertinoActivityIndicator(radius: 14),
          ),
          error: (e, st) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                'Error loading shop: $e',
                style: const TextStyle(color: AppColors.destructive),
              ),
            ),
          ),
          data: (shopId) {
            if (shopId == null) {
              return Center(
                child: Text(
                  'Not logged in as seller.',
                  style: TextStyle(color: context.colors.textSecondary),
                ),
              );
            }
            final shopState = ref.watch(shopProfileProvider(shopId));

            return shopState.when(
              data: (shop) {
                // Pre-fill
                if (_bioController.text.isEmpty && shop.description.isNotEmpty) {
                  _bioController.text = shop.description;
                }
                if (_addressController.text.isEmpty &&
                    shop.shortAddress.isNotEmpty) {
                  _addressController.text = shop.shortAddress;
                }

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.md,
                      ),
                      children: [
                        // Cover Banner & Overlapping Profile Avatar
                        Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.bottomCenter,
                          children: [
                            // Cover Banner Container
                            InkWell(
                              onTap: () => _pickImage(true),
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                height: 160,
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 40),
                                decoration: BoxDecoration(
                                  color: context.colors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: context.colors.border.withValues(alpha: 0.5),
                                    width: 0.5,
                                  ),
                                  image: _newCoverBytes != null
                                      ? DecorationImage(
                                          image: MemoryImage(_newCoverBytes!),
                                          fit: BoxFit.cover,
                                        )
                                      : (shop.coverUrl != null &&
                                                shop.coverUrl!.isNotEmpty
                                            ? DecorationImage(
                                                image: NetworkImage(shop.coverUrl!),
                                                fit: BoxFit.cover,
                                              )
                                            : null),
                                ),
                                child: Stack(
                                  children: [
                                    Positioned(
                                      top: 10,
                                      right: 10,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(20),
                                        child: BackdropFilter(
                                          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            color: Colors.black.withValues(alpha: 0.4),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.camera_alt_rounded,
                                                  size: 14,
                                                  color: Colors.white,
                                                ),
                                                SizedBox(width: 4),
                                                Text(
                                                  'Edit Banner',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Overlapping Profile Logo
                            Positioned(
                              bottom: 0,
                              child: InkWell(
                                onTap: () => _pickImage(false),
                                borderRadius: BorderRadius.circular(44),
                                child: Stack(
                                  alignment: Alignment.bottomRight,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        color: context.colors.surface,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.1),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: CircleAvatar(
                                        radius: 40,
                                        backgroundColor: context.colors.surfaceVariant,
                                        backgroundImage: _newLogoBytes != null
                                            ? MemoryImage(_newLogoBytes!) as ImageProvider
                                            : (shop.logoUrl != null &&
                                                      shop.logoUrl!.isNotEmpty
                                                  ? NetworkImage(shop.logoUrl!)
                                                  : null),
                                        child: (_newLogoBytes == null &&
                                                (shop.logoUrl == null ||
                                                    shop.logoUrl!.isEmpty))
                                            ? Icon(
                                                Icons.store_rounded,
                                                size: 36,
                                                color: context.colors.textSecondary,
                                              )
                                            : null,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: const BoxDecoration(
                                        color: AppColors.primary,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.edit_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Section: Shop Information
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            'SHOP INFORMATION',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ),

                        // Read-only Shop Name Card
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: context.colors.border.withValues(alpha: 0.5),
                              width: 0.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 18,
                                color: context.colors.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Verified Business Name',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: context.colors.textSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      shop.name,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.2,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF34C759).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'Verified',
                                  style: TextStyle(
                                    color: Color(0xFF34C759),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        ChawaTextField(
                          label: 'Bio / Description',
                          controller: _bioController,
                          maxLines: 3,
                          hint: 'Tell customers about your brand and specialty...',
                        ),
                        const SizedBox(height: 14),

                        ChawaTextField(
                          label: 'Physical Store Address',
                          controller: _addressController,
                          maxLines: 2,
                          hint: 'Store location, floor, market or avenue...',
                        ),
                        const SizedBox(height: 26),

                        // Section: Merchant Tools & Support
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            'MERCHANT TOOLS & NAVIGATION',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: context.colors.border.withValues(alpha: 0.5),
                              width: 0.5,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Column(
                              children: [
                                _buildNavTile(
                                  context,
                                  icon: Icons.card_giftcard_rounded,
                                  iconColor: const Color(0xFFD97706),
                                  title: 'Promotions, Vouchers & Scratch Rewards',
                                  subtitle: 'Create shop coupons for Scratch Cards & Story Highlights',
                                  onTap: () => context.push(RoutePaths.sellerPromotions),
                                ),
                                _buildDivider(context),
                                _buildNavTile(
                                  context,
                                  icon: Icons.analytics_rounded,
                                  iconColor: const Color(0xFF5856D6),
                                  title: 'Analytics & Sales Performance',
                                  subtitle: 'Inspect order volumes and product sales',
                                  onTap: () => context.push(RoutePaths.sellerAnalytics),
                                ),
                                _buildDivider(context),
                                _buildNavTile(
                                  context,
                                  icon: Icons.account_balance_wallet_rounded,
                                  iconColor: const Color(0xFF34C759),
                                  title: 'Earnings & Payout Settlements',
                                  subtitle: 'Weekly transfers and commission history',
                                  onTap: () => context.push(RoutePaths.sellerEarnings),
                                ),
                                _buildDivider(context),
                                _buildNavTile(
                                  context,
                                  icon: Icons.video_library_rounded,
                                  iconColor: const Color(0xFFFF2D55),
                                  title: 'Shoppable Video Reels',
                                  subtitle: 'Upload product showcase video clips',
                                  onTap: () => context.push(RoutePaths.sellerVideos),
                                ),
                                _buildDivider(context),
                                _buildNavTile(
                                  context,
                                  icon: Icons.storefront_rounded,
                                  iconColor: AppColors.primary,
                                  title: 'Customer Marketplace View',
                                  subtitle: 'Browse live shops, feeds, and products',
                                  onTap: () => context.go(RoutePaths.customerHome),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 26),

                        // Section: App Appearance
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            'APP APPEARANCE',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ),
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
                          child: _buildThemeToggle(context, ref),
                        ),
                        const SizedBox(height: 36),

                        // Save Changes CTA
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isSaving
                                ? null
                                : () => _saveSettings(shop.id, shop),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _isSaving
                                ? const CupertinoActivityIndicator(
                                    color: Colors.white,
                                    radius: 10,
                                  )
                                : const Text(
                                    'Save Changes',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const Center(
                child: CupertinoActivityIndicator(radius: 14),
              ),
              error: (err, stack) => Center(
                child: Text('Error: $err'),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildNavTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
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
              size: 20,
              color: context.colors.textSecondary.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    return Divider(
      height: 0.5,
      thickness: 0.5,
      indent: 66,
      color: context.colors.border.withValues(alpha: 0.4),
    );
  }

  Widget _buildThemeToggle(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Interface Theme',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: context.colors.textPrimary,
              ),
            ),
            Icon(
              themeMode == ThemeMode.dark
                  ? Icons.dark_mode_rounded
                  : (themeMode == ThemeMode.light
                      ? Icons.light_mode_rounded
                      : Icons.brightness_auto_rounded),
              size: 18,
              color: AppColors.primary,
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
                child: Text('System', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              ),
              ThemeMode.light: Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Light', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              ),
              ThemeMode.dark: Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Dark', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              ),
            },
            onValueChanged: (newMode) {
              if (newMode != null) {
                ref.read(themeModeProvider.notifier).setTheme(newMode);
              }
            },
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: ChawaAccentTheme.values.map((accent) {
            final isSelected = ref.watch(accentThemeProvider) == accent;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    SoundService.playTap(ref);
                    ref.read(accentThemeProvider.notifier).setAccent(accent);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? accent.primary.withValues(alpha: 0.14)
                          : context.colors.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? accent.primary : Colors.transparent,
                      ),
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(radius: 9, backgroundColor: accent.primary),
                        const SizedBox(height: 4),
                        Text(
                          accent.label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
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
          onChanged: (val) =>
              ref.read(soundEnabledProvider.notifier).setEnabled(val),
        ),
      ],
    );
  }
}
