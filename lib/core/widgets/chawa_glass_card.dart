import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/theme/app_gradients.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// Apple Human Interface Guidelines (HIG) Glassmorphic Material Card.
///
/// Features:
/// - Specular hairline highlight along the top edge (simulating real light reflection)
/// - Subtle material surface gradient depth
/// - Multi-stop soft ambient elevation shadow
/// - Optional frosted Gaussian blur when layering over imagery or video
class ChawaGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool frosted;
  final bool elevated;
  final VoidCallback? onTap;
  final Color? customSurfaceColor;
  final Gradient? customGradient;
  final Clip clipBehavior;

  const ChawaGlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 18.0,
    this.frosted = false,
    this.elevated = false,
    this.onTap,
    this.customSurfaceColor,
    this.customGradient,
    this.clipBehavior = Clip.antiAlias,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    final gradient = customGradient ??
        (elevated
            ? (isDark
                ? AppGradients.elevatedSurfaceDark
                : AppGradients.elevatedSurfaceLight)
            : (isDark
                ? AppGradients.cardSurfaceDark
                : AppGradients.cardSurfaceLight));

    final specularBorder = isDark
        ? AppGradients.specularBorderDark()
        : AppGradients.specularBorderLight();

    Widget cardContent = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: customSurfaceColor ??
            (frosted
                ? (isDark
                    ? const Color(0xFF1C1C1E).withValues(alpha: 0.75)
                    : Colors.white.withValues(alpha: 0.82))
                : null),
        gradient: frosted ? null : gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        border: specularBorder,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.04),
            blurRadius: elevated ? 18 : 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );

    if (frosted) {
      cardContent = ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: cardContent,
        ),
      );
    }

    if (onTap != null) {
      cardContent = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap!();
          },
          borderRadius: BorderRadius.circular(borderRadius),
          child: cardContent,
        ),
      );
    }

    if (margin != null) {
      cardContent = Padding(padding: margin!, child: cardContent);
    }

    return cardContent;
  }
}
