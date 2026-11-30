import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/theme_provider.dart';
import '../../../core/services/sound_service.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// R13: Rider Settings Screen (Polished to Apple HIG)
class RiderSettingsScreen extends ConsumerStatefulWidget {
  const RiderSettingsScreen({super.key});

  @override
  ConsumerState<RiderSettingsScreen> createState() => _RiderSettingsScreenState();
}

class _RiderSettingsScreenState extends ConsumerState<RiderSettingsScreen> {
  bool _avoidTolls = false;
  bool _voiceNavigation = true;
  String _selectedGpsApp = 'Google Maps';

  void _showGpsPicker() {
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Default GPS Navigation App'),
        message: const Text('Choose your preferred turn-by-turn navigation provider.'),
        actions: [
          for (final app in ['Google Maps', 'Waze', 'Apple Maps'])
            CupertinoActionSheetAction(
              onPressed: () {
                setState(() => _selectedGpsApp = app);
                Navigator.pop(ctx);
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(app),
                  if (_selectedGpsApp == app) ...[
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ],
                ],
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                    context.go(RoutePaths.riderDashboard);
                  }
                },
              ),
              title: Text(
                'Rider Settings',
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
        child: Center(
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
                // Section: Navigation & GPS
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'NAVIGATION & GPS PREFERENCES',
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
                        // GPS App Selector Tile
                        InkWell(
                          onTap: _showGpsPicker,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF007AFF).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.map_rounded,
                                    color: Color(0xFF007AFF),
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Default Navigation App',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: context.colors.textPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  _selectedGpsApp,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 20,
                                  color: context.colors.textSecondary.withValues(alpha: 0.6),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Divider(
                          height: 0.5,
                          thickness: 0.5,
                          indent: 52,
                          color: context.colors.border.withValues(alpha: 0.4),
                        ),

                        // Avoid Tolls Switch
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFF9500).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.toll_rounded,
                                  color: Color(0xFFFF9500),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Avoid Toll Roads',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Prefer standard arterial routes',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: context.colors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              CupertinoSwitch(
                                value: _avoidTolls,
                                activeTrackColor: AppColors.primary,
                                onChanged: (val) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _avoidTolls = val);
                                },
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          height: 0.5,
                          thickness: 0.5,
                          indent: 52,
                          color: context.colors.border.withValues(alpha: 0.4),
                        ),

                        // Voice Navigation Switch
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF34C759).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.volume_up_rounded,
                                  color: Color(0xFF34C759),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Voice Turn-by-Turn Prompt',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Audible directions for helmet headsets',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: context.colors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              CupertinoSwitch(
                                value: _voiceNavigation,
                                activeTrackColor: AppColors.primary,
                                onChanged: (val) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _voiceNavigation = val);
                                },
                              ),
                            ],
                          ),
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
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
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
                HapticFeedback.selectionClick();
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
