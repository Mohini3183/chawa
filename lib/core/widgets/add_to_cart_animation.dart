import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../services/sound_service.dart';
import 'app_image.dart';

/// Feature #9: Add-to-Cart Parabolic Flight Animation.
/// Launches a floating product thumbnail / emerald bag orb that arcs across the screen
/// into the bottom shopping bag target with haptic & acoustic feedback.
class AddToCartAnimator {
  AddToCartAnimator._();

  static void fly(
    BuildContext context, {
    WidgetRef? ref,
    String? imageUrl,
    Offset? startOffset,
    Offset? endOffset,
  }) {
    if (ref != null) {
      SoundService.playAddToCart(ref);
    }

    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    final mediaSize = MediaQuery.sizeOf(context);
    final start = startOffset ?? Offset(mediaSize.width * 0.5, mediaSize.height * 0.35);
    final end = endOffset ?? Offset(mediaSize.width * 0.78, mediaSize.height - 48);

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _FlyingCartOrb(
        start: start,
        end: end,
        imageUrl: imageUrl,
        onComplete: () {
          if (entry.mounted) {
            entry.remove();
          }
        },
      ),
    );
    overlay.insert(entry);
  }
}

class _FlyingCartOrb extends StatefulWidget {
  final Offset start;
  final Offset end;
  final String? imageUrl;
  final VoidCallback onComplete;

  const _FlyingCartOrb({
    required this.start,
    required this.end,
    this.imageUrl,
    required this.onComplete,
  });

  @override
  State<_FlyingCartOrb> createState() => _FlyingCartOrbState();
}

class _FlyingCartOrbState extends State<_FlyingCartOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onComplete();
        }
      });

    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Offset _evaluateQuadraticBezier(double t, Offset p0, Offset p1, Offset p2) {
    final u = 1 - t;
    final x = u * u * p0.dx + 2 * u * t * p1.dx + t * t * p2.dx;
    final y = u * u * p0.dy + 2 * u * t * p1.dy + t * t * p2.dy;
    return Offset(x, y);
  }

  @override
  Widget build(BuildContext context) {
    final controlPoint = Offset(
      (widget.start.dx + widget.end.dx) * 0.5 + 40,
      (widget.start.dy < widget.end.dy ? widget.start.dy : widget.end.dy) - 110,
    );

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _curved,
        builder: (context, child) {
          final t = _curved.value;
          final pos = _evaluateQuadraticBezier(
            t,
            widget.start,
            controlPoint,
            widget.end,
          );
          final scale = lerpDouble(1.0, 0.28, t) ?? 1.0;
          final opacity = t > 0.85 ? ((1.0 - t) / 0.15).clamp(0.0, 1.0) : 1.0;

          return Stack(
            children: [
              Positioned(
                left: pos.dx - 28,
                top: pos.dy - 28,
                child: Opacity(
                  opacity: opacity,
                  child: Transform.scale(
                    scale: scale,
                    child: child,
                  ),
                ),
              ),
            ],
          );
        },
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.45),
                blurRadius: 16,
                spreadRadius: 2,
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: widget.imageUrl != null && widget.imageUrl!.isNotEmpty
              ? AppImage(
                  widget.imageUrl!,
                  fit: BoxFit.cover,
                )
              : const Icon(
                  Icons.shopping_bag_rounded,
                  color: Colors.white,
                  size: 26,
                ),
        ),
      ),
    );
  }
}

