import 'package:flutter/material.dart';

/// Chawa brand color palette: Apple Human Interface Guidelines (HIG) theme.
/// Clean, world-class iOS system colors supporting Day and True OLED Night modes.
class AppColors {
  AppColors._();

  // ─── Primary Brand (Apple System Blue) ───
  static const Color primary = Color(0xFF007AFF); // Apple System Blue
  static const Color primaryDark = Color(0xFF0056B3); // Deep Apple Blue
  static const Color primaryLight = Color(0xFF0A84FF); // Apple Dark Mode Blue
  static const Color primaryTint = Color(0xFFF0F6FF); // Soft Blue 50
  static const Color primarySurface = Color(0xFF0C2444); // Deep Navy Surface

  // ─── Brand Gradients ───
  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF007AFF), Color(0xFF0056B3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient glassGradient = LinearGradient(
    colors: [Colors.white24, Colors.white10],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ─── Accent (Apple System Amber / Gold) ───
  static const Color accent = Color(0xFFFF9500); // Apple System Orange / Gold
  static const Color accentDark = Color(0xFFD97706);
  static const Color accentLight = Color(0xFFFFE0B2);
  static const Color accentSurface = Color(0xFFFFF8E7);

  // ─── Neutrals (Day / Light Mode - Apple iOS Standard) ───
  static const Color backgroundLight = Color(0xFFF2F2F7); // Apple System Grouped Gray 6
  static const Color surface = Color(0xFFFFFFFF); // Pure White Cards
  static const Color surfaceVariant = Color(0xFFF2F2F7); // Apple System Gray 6
  static const Color warningSurface = Color(0xFFFFF8E7);
  static const Color textPrimary = Color(0xFF1C1C1E); // Apple System Label (Slate 900)
  static const Color textSecondary = Color(0xFF6C6C70); // Apple Secondary Label
  static const Color textTertiary = Color(0xFF8E8E93); // Apple Tertiary Label
  static const Color divider = Color(0xFFE5E5EA); // Apple System Gray 5 Separator
  static const Color border = Color(0xFFE5E5EA); // Apple Hairline
  static const Color inputFill = Color(0xFFE5E5EA); // Apple System Fill
  static const Color shimmerBase = Color(0xFFE5E5EA);
  static const Color shimmerHighlight = Color(0xFFF2F2F7);

  // ─── Semantic Colors (Apple HIG) ───
  static const Color success = Color(0xFF34C759); // Apple System Green
  static const Color successLight = Color(0xFFE8F9ED);
  static const Color warning = Color(0xFFFF9500); // Apple System Orange
  static const Color warningLight = Color(0xFFFFF4E5);
  static const Color warningDark = Color(0xFFD97706);
  static const Color destructive = Color(0xFFFF3B30); // Apple System Red
  static const Color destructiveLight = Color(0xFFFFECEB);
  static const Color error = destructive;
  static const Color errorLight = destructiveLight;
  static const Color secondary = accent;
  static const Color info = Color(0xFF007AFF); // Apple System Blue
  static const Color infoLight = Color(0xFFE5F1FF);

  // ─── Dark Mode (Apple iOS True OLED Dark Mode) ───
  static const Color darkBackground = Color(0xFF000000); // Apple System OLED Black
  static const Color darkSurface = Color(0xFF1C1C1E); // Apple Secondary System Background
  static const Color darkSurfaceElevated = Color(0xFF2C2C2E); // Apple Tertiary System Background
  static const Color darkTextPrimary = Color(0xFFFFFFFF); // Apple System White
  static const Color darkTextSecondary = Color(0xFF8E8E93); // Apple Dark Secondary Label
  static const Color darkDivider = Color(0xFF38383A); // Apple Dark Separator
  static const Color darkBorder = Color(0xFF38383A); // Apple Dark Hairline
  static const Color darkInputFill = Color(0xFF2C2C2E); // Apple Dark Fill

  // ─── Badges ───
  static const Color verifiedBadge = Color(0xFF007AFF); // Apple Blue
  static const Color onlineBadge = Color(0xFF34C759); // Apple Green
  static const Color offlineBadge = Color(0xFF8E8E93);
  static const Color unreadBadge = Color(0xFFFF3B30);

  // ─── Rating (Apple System Amber) ───
  static const Color ratingFilled = Color(0xFFFF9500);
  static const Color ratingEmpty = Color(0xFFD1D1D6);

  // ─── Order Status Colors ───
  static const Color statusPlaced = Color(0xFF007AFF);
  static const Color statusAccepted = Color(0xFF34C759);
  static const Color statusPacked = Color(0xFF5856D6);
  static const Color statusReady = Color(0xFFFF9500);
  static const Color statusPickedUp = Color(0xFF007AFF);
  static const Color statusDelivered = Color(0xFF34C759);
  static const Color statusRejected = Color(0xFFFF3B30);
  static const Color statusCancelled = Color(0xFF8E8E93);
}

/// Natural Apple HIG elevation shadows (no neon or harsh colored glows)
class AppGlows {
  AppGlows._();

  static List<BoxShadow> get primaryGlow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 10,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get accentGlow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 10,
      offset: const Offset(0, 2),
    ),
  ];
}
