import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_gradients.dart';

/// Semantic colors for Chawa that switch between Light and Dark mode.
class ChawaColors extends ThemeExtension<ChawaColors> {
  final Color surface;
  final Color surfaceVariant;
  final Color primarySurface;
  final Color background;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color divider;
  final Color border;
  final Color inputFill;
  final Color shimmerBase;
  final Color shimmerHighlight;
  final Color verifiedBadge;

  const ChawaColors({
    required this.surface,
    required this.surfaceVariant,
    required this.primarySurface,
    required this.background,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.divider,
    required this.border,
    required this.inputFill,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.verifiedBadge,
  });

  @override
  ChawaColors copyWith({
    Color? surface,
    Color? surfaceVariant,
    Color? primarySurface,
    Color? background,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? divider,
    Color? border,
    Color? inputFill,
    Color? shimmerBase,
    Color? shimmerHighlight,
    Color? verifiedBadge,
  }) {
    return ChawaColors(
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      primarySurface: primarySurface ?? this.primarySurface,
      background: background ?? this.background,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      divider: divider ?? this.divider,
      border: border ?? this.border,
      inputFill: inputFill ?? this.inputFill,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
      verifiedBadge: verifiedBadge ?? this.verifiedBadge,
    );
  }

  @override
  ChawaColors lerp(ThemeExtension<ChawaColors>? other, double t) {
    if (other is! ChawaColors) return this;
    return ChawaColors(
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      primarySurface: Color.lerp(primarySurface, other.primarySurface, t)!,
      background: Color.lerp(background, other.background, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      border: Color.lerp(border, other.border, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight: Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
      verifiedBadge: Color.lerp(verifiedBadge, other.verifiedBadge, t)!,
    );
  }

  // Define Light (Day) Mode
  static const light = ChawaColors(
    surface: AppColors.surface, // Pure White
    surfaceVariant: AppColors.surfaceVariant, // Slate 100
    primarySurface: AppColors.primaryTint, // Soft Emerald 50
    background: AppColors.backgroundLight, // Porcelain Slate 50
    textPrimary: AppColors.textPrimary, // Deep Slate 900
    textSecondary: AppColors.textSecondary, // Slate 600
    textTertiary: AppColors.textTertiary, // Slate 400
    divider: AppColors.divider, // Slate 200
    border: AppColors.border, // Slate 300
    inputFill: AppColors.inputFill, // Slate 50
    shimmerBase: AppColors.shimmerBase,
    shimmerHighlight: AppColors.shimmerHighlight,
    verifiedBadge: AppColors.verifiedBadge, // Emerald 600
  );

  // Define Dark (Night) Mode - Apple iOS OLED
  static const dark = ChawaColors(
    surface: AppColors.darkSurface, // Apple Dark Card (0xFF1C1C1E)
    surfaceVariant: AppColors.darkSurfaceElevated, // Apple Dark Secondary (0xFF2C2C2E)
    primarySurface: AppColors.primarySurface, // Navy Container
    background: AppColors.darkBackground, // Apple OLED Black (0xFF000000)
    textPrimary: AppColors.darkTextPrimary, // Pure White (0xFFFFFFFF)
    textSecondary: AppColors.darkTextSecondary, // Apple Secondary Label (0xFF8E8E93)
    textTertiary: Color(0xFF636366), // Apple Tertiary Label
    divider: AppColors.darkDivider, // Apple Separator (0xFF38383A)
    border: AppColors.darkBorder, // Apple Hairline (0xFF38383A)
    inputFill: AppColors.darkInputFill, // Apple Dark Fill (0xFF2C2C2E)
    shimmerBase: Color(0xFF1C1C1E),
    shimmerHighlight: Color(0xFF2C2C2E),
    verifiedBadge: AppColors.primaryLight, // Apple Dark Blue (0xFF0A84FF)
  );

  bool get isDarkMode => background == AppColors.darkBackground;
}

extension ChawaColorsExtension on BuildContext {
  ChawaColors get colors =>
      Theme.of(this).extension<ChawaColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? ChawaColors.dark
          : ChawaColors.light);
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
  LinearGradient get cardGradient =>
      isDarkMode ? AppGradients.cardSurfaceDark : AppGradients.cardSurfaceLight;
  LinearGradient get elevatedCardGradient => isDarkMode
      ? AppGradients.elevatedSurfaceDark
      : AppGradients.elevatedSurfaceLight;
  Border get specularBorder => isDarkMode
      ? AppGradients.specularBorderDark()
      : AppGradients.specularBorderLight();
}
