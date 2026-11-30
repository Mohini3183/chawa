import 'package:flutter/material.dart';
import '../../app/theme/app_gradients.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

enum ChawaAmbientType {
  emerald,
  indigo,
  sunset,
  neutral,
  none,
}

/// Atmospheric Ambient Background with Apple HIG depth and luminous background elements.
///
/// Features:
/// - Base responsive canvas background.
/// - Atmospheric top radial glow wash.
/// - Layered floating radiant bokeh orbs (primary, secondary, and tertiary).
/// - Organic ambient contour rings in the background.
/// - 100% hardware-accelerated with zero canvas overdraw or scroll hitches.
class ChawaAmbientBackground extends StatelessWidget {
  final Widget child;
  final ChawaAmbientType type;
  final double? height;

  const ChawaAmbientBackground({
    super.key,
    required this.child,
    this.type = ChawaAmbientType.emerald,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (type == ChawaAmbientType.none) {
      return Container(
        color: context.colors.background,
        child: child,
      );
    }

    final isDark = context.isDarkMode;

    RadialGradient washGradient;
    RadialGradient primaryOrb;
    RadialGradient secondaryOrb;
    RadialGradient? tertiaryOrb;

    switch (type) {
      case ChawaAmbientType.emerald:
        washGradient = AppGradients.ambientEmerald(isDark: isDark);
        primaryOrb = AppGradients.orbEmerald(isDark: isDark);
        secondaryOrb = AppGradients.orbCyan(isDark: isDark);
        tertiaryOrb = AppGradients.orbIndigo(isDark: isDark);
        break;
      case ChawaAmbientType.indigo:
        washGradient = AppGradients.ambientIndigo(isDark: isDark);
        primaryOrb = AppGradients.orbIndigo(isDark: isDark);
        secondaryOrb = AppGradients.orbCyan(isDark: isDark);
        tertiaryOrb = AppGradients.orbSunset(isDark: isDark);
        break;
      case ChawaAmbientType.sunset:
        washGradient = AppGradients.ambientSunset(isDark: isDark);
        primaryOrb = AppGradients.orbSunset(isDark: isDark);
        secondaryOrb = AppGradients.orbIndigo(isDark: isDark);
        tertiaryOrb = AppGradients.orbEmerald(isDark: isDark);
        break;
      case ChawaAmbientType.neutral:
        washGradient = AppGradients.ambientNeutral(isDark: isDark);
        primaryOrb = AppGradients.orbCyan(isDark: isDark);
        secondaryOrb = AppGradients.orbEmerald(isDark: isDark);
        tertiaryOrb = null;
        break;
      case ChawaAmbientType.none:
        washGradient = AppGradients.ambientNeutral(isDark: isDark);
        primaryOrb = AppGradients.orbEmerald(isDark: isDark);
        secondaryOrb = AppGradients.orbCyan(isDark: isDark);
        tertiaryOrb = null;
        break;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Layer 0: Base canvas color
        Positioned.fill(
          child: ColoredBox(color: context.colors.background),
        ),

        // Layer 1: Top Atmospheric ambient radial wash
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: height ?? 460,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: washGradient),
            ),
          ),
        ),

        // Layer 2: Floating Primary Radiant Bokeh Orb (Top-Right)
        Positioned(
          top: -50,
          right: -50,
          width: 340,
          height: 340,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: primaryOrb,
              ),
            ),
          ),
        ),

        // Layer 3: Organic Ambient Contour Ring around Primary Orb
        Positioned(
          top: -30,
          right: -30,
          width: 300,
          height: 300,
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(
                    alpha: isDark ? 0.04 : 0.08,
                  ),
                  width: 1.0,
                ),
              ),
            ),
          ),
        ),

        // Layer 4: Floating Secondary Radiant Bokeh Orb (Mid-Left)
        Positioned(
          top: 360,
          left: -70,
          width: 280,
          height: 280,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: secondaryOrb,
              ),
            ),
          ),
        ),

        // Layer 5: Secondary Ambient Contour Ring (Mid-Left)
        Positioned(
          top: 390,
          left: -40,
          width: 220,
          height: 220,
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(
                    alpha: isDark ? 0.03 : 0.06,
                  ),
                  width: 1.0,
                ),
              ),
            ),
          ),
        ),

        // Layer 6: Optional Tertiary Radiant Bokeh Orb (Lower-Right)
        if (tertiaryOrb != null)
          Positioned(
            bottom: 60,
            right: -60,
            width: 260,
            height: 260,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: tertiaryOrb,
                ),
              ),
            ),
          ),

        // Layer 7: Foreground Content (Interactive UI, Glass Cards, ScrollViews)
        child,
      ],
    );
  }
}
