import 'package:flutter/material.dart';

/// Apple Human Interface Guidelines (HIG) Gradient Tokens.
/// Provides atmospheric ambient background glows, material surface ramps,
/// specular hairline highlights, and tactile button gradients.
class AppGradients {
  AppGradients._();

  // ─── Ambient Top Radial Glows (Atmospheric Backgrounds) ───

  /// Subtle emerald-teal ambient glow for Home, Discovery, and Store screens
  static RadialGradient ambientEmerald({bool isDark = true}) => RadialGradient(
        center: const Alignment(0.15, -0.95),
        radius: 1.25,
        colors: isDark
            ? [
                const Color(0xFF00C896).withValues(alpha: 0.08),
                const Color(0xFF007AFF).withValues(alpha: 0.04),
                Colors.transparent,
              ]
            : [
                const Color(0xFF00C896).withValues(alpha: 0.05),
                const Color(0xFF007AFF).withValues(alpha: 0.02),
                Colors.transparent,
              ],
        stops: const [0.0, 0.45, 1.0],
      );

  /// Apple Intelligence inspired iridescent aurora glow for AI & Search
  static RadialGradient ambientIndigo({bool isDark = true}) => RadialGradient(
        center: const Alignment(0.0, -0.92),
        radius: 1.3,
        colors: isDark
            ? [
                const Color(0xFF6366F1).withValues(alpha: 0.12),
                const Color(0xFF8B5CF6).withValues(alpha: 0.07),
                const Color(0xFF06B6D4).withValues(alpha: 0.03),
                Colors.transparent,
              ]
            : [
                const Color(0xFF6366F1).withValues(alpha: 0.06),
                const Color(0xFF8B5CF6).withValues(alpha: 0.03),
                const Color(0xFF06B6D4).withValues(alpha: 0.015),
                Colors.transparent,
              ],
        stops: const [0.0, 0.35, 0.65, 1.0],
      );

  /// Warm sunset-amber ambient glow for Flash Deals, Cart, and Checkout
  static RadialGradient ambientSunset({bool isDark = true}) => RadialGradient(
        center: const Alignment(-0.1, -0.95),
        radius: 1.2,
        colors: isDark
            ? [
                const Color(0xFFFF9500).withValues(alpha: 0.08),
                const Color(0xFFFF3B30).withValues(alpha: 0.04),
                Colors.transparent,
              ]
            : [
                const Color(0xFFFF9500).withValues(alpha: 0.05),
                const Color(0xFFFF3B30).withValues(alpha: 0.02),
                Colors.transparent,
              ],
        stops: const [0.0, 0.45, 1.0],
      );

  /// Neutral Apple frosted glass glow
  static RadialGradient ambientNeutral({bool isDark = true}) => RadialGradient(
        center: const Alignment(0.0, -1.0),
        radius: 1.1,
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.04),
                Colors.transparent,
              ]
            : [
                Colors.white.withValues(alpha: 0.6),
                Colors.transparent,
              ],
        stops: const [0.0, 1.0],
      );

  // ─── Material Surface Gradients (Apple Glass & Card Depths) ───

  /// Card surface in dark mode: top-left catches subtle ambient light
  static const LinearGradient cardSurfaceDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF222226),
      Color(0xFF17171A),
    ],
  );

  /// Card surface in light mode: pristine white with delicate bottom-right tint
  static const LinearGradient cardSurfaceLight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFFFFF),
      Color(0xFFF9FAFC),
    ],
  );

  /// Elevated card surface in dark mode (modals, hero cards, floating pills)
  static const LinearGradient elevatedSurfaceDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF2C2C30),
      Color(0xFF1F1F23),
    ],
  );

  /// Elevated card surface in light mode
  static const LinearGradient elevatedSurfaceLight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFFFFF),
      Color(0xFFF4F6F8),
    ],
  );

  // ─── Specular Highlight Hairline Borders (Simulating Physical Lighting) ───

  // ─── Radiant Floating Bokeh Orbs (Background Elements) ───

  /// Vibrant emerald/cyan orb gradient for top-right background
  static RadialGradient orbEmerald({bool isDark = true}) => RadialGradient(
        center: Alignment.center,
        radius: 0.85,
        colors: isDark
            ? [
                const Color(0xFF00C896).withValues(alpha: 0.22),
                const Color(0xFF06B6D4).withValues(alpha: 0.12),
                const Color(0xFF007AFF).withValues(alpha: 0.04),
                Colors.transparent,
              ]
            : [
                const Color(0xFF10B981).withValues(alpha: 0.16),
                const Color(0xFF06B6D4).withValues(alpha: 0.08),
                const Color(0xFF007AFF).withValues(alpha: 0.03),
                Colors.transparent,
              ],
        stops: const [0.0, 0.45, 0.75, 1.0],
      );

  /// Electric indigo/violet orb gradient for mid-left background
  static RadialGradient orbIndigo({bool isDark = true}) => RadialGradient(
        center: Alignment.center,
        radius: 0.85,
        colors: isDark
            ? [
                const Color(0xFF6366F1).withValues(alpha: 0.20),
                const Color(0xFF8B5CF6).withValues(alpha: 0.12),
                const Color(0xFFEC4899).withValues(alpha: 0.04),
                Colors.transparent,
              ]
            : [
                const Color(0xFF818CF8).withValues(alpha: 0.14),
                const Color(0xFFA78BFA).withValues(alpha: 0.07),
                const Color(0xFFF472B6).withValues(alpha: 0.03),
                Colors.transparent,
              ],
        stops: const [0.0, 0.45, 0.75, 1.0],
      );

  /// Warm amber/coral orb gradient for bottom or sunset themes
  static RadialGradient orbSunset({bool isDark = true}) => RadialGradient(
        center: Alignment.center,
        radius: 0.85,
        colors: isDark
            ? [
                const Color(0xFFFF9500).withValues(alpha: 0.20),
                const Color(0xFFFF3B30).withValues(alpha: 0.10),
                Colors.transparent,
              ]
            : [
                const Color(0xFFFBBF24).withValues(alpha: 0.14),
                const Color(0xFFF87171).withValues(alpha: 0.07),
                Colors.transparent,
              ],
        stops: const [0.0, 0.5, 1.0],
      );

  /// Cyan/Azure accent orb gradient
  static RadialGradient orbCyan({bool isDark = true}) => RadialGradient(
        center: Alignment.center,
        radius: 0.85,
        colors: isDark
            ? [
                const Color(0xFF06B6D4).withValues(alpha: 0.16),
                const Color(0xFF0284C7).withValues(alpha: 0.08),
                Colors.transparent,
              ]
            : [
                const Color(0xFF38BDF8).withValues(alpha: 0.12),
                const Color(0xFF67E8F9).withValues(alpha: 0.05),
                Colors.transparent,
              ],
        stops: const [0.0, 0.55, 1.0],
      );

  /// Hairline border in dark mode (uniform colors ensure Flutter borderRadius does not assert)
  static Border specularBorderDark({double width = 0.5}) => Border.all(
        color: Colors.white.withValues(alpha: 0.12),
        width: width,
      );

  /// Hairline border in light mode
  static Border specularBorderLight({double width = 0.5}) => Border.all(
        color: Colors.black.withValues(alpha: 0.08),
        width: width,
      );

  // ─── Action & Status Gradients ───

  /// Radiant primary Apple Blue button gradient
  static const LinearGradient primaryButton = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0A84FF),
      Color(0xFF0066D6),
    ],
  );

  /// Radiant brand Emerald button gradient
  static const LinearGradient emeraldButton = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF00C896),
      Color(0xFF009B74),
    ],
  );

  /// Flash Deal countdown timer glowing pill gradient
  static const LinearGradient flashDealTimer = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFF3B30),
      Color(0xFFD70015),
    ],
  );

  /// AI / Aurora accent gradient for intelligence badges
  static const LinearGradient aiBadgeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF6366F1),
      Color(0xFF8B5CF6),
      Color(0xFF06B6D4),
    ],
  );
}
