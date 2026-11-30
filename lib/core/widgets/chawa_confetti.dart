import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Celebratory Confetti Particle Widget & Overlay (Feature #1).
/// Uses a finite duration AnimationController so `pumpAndSettle` in tests
/// settles deterministically without infinite animation timeouts.
class ChawaConfetti extends StatefulWidget {
  final Widget child;
  final bool autoPlay;
  final Duration duration;
  final int particleCount;

  const ChawaConfetti({
    super.key,
    required this.child,
    this.autoPlay = true,
    this.duration = const Duration(milliseconds: 2600),
    this.particleCount = 56,
  });

  /// Triggers a temporary full-screen celebratory confetti burst over the current screen.
  static void burst(BuildContext context) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => Positioned.fill(
        child: IgnorePointer(
          child: _ConfettiBurstLayer(
            onComplete: () {
              if (entry.mounted) {
                entry.remove();
              }
            },
          ),
        ),
      ),
    );
    overlay.insert(entry);
  }

  @override
  State<ChawaConfetti> createState() => ChawaConfettiState();
}

class ChawaConfettiState extends State<ChawaConfetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<_ConfettiParticle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _particles = _generateParticles(widget.particleCount);
    if (widget.autoPlay) {
      _controller.forward();
    }
  }

  /// Replay the celebratory confetti animation.
  void play() {
    setState(() {
      _particles = _generateParticles(widget.particleCount);
    });
    _controller.forward(from: 0.0);
  }

  List<_ConfettiParticle> _generateParticles(int count) {
    final rng = math.Random(42);
    const palette = <Color>[
      Color(0xFF00C896), // Emerald
      Color(0xFFF59E0B), // Sunset Gold
      Color(0xFF007AFF), // Royal Blue
      Color(0xFF8B5CF6), // Violet Aurora
      Color(0xFFFF2D55), // Coral Pink
      Color(0xFF06B6D4), // Cyan
    ];
    return List.generate(count, (index) {
      return _ConfettiParticle(
        startX: rng.nextDouble(),
        startY: -0.05 - (rng.nextDouble() * 0.35),
        velocityX: (rng.nextDouble() - 0.5) * 0.35,
        velocityY: 0.45 + rng.nextDouble() * 0.65,
        rotationSpeed: (rng.nextDouble() - 0.5) * 8.0,
        size: 6.0 + rng.nextDouble() * 6.0,
        color: palette[index % palette.length],
        shapeType: index % 3,
        swayPhase: rng.nextDouble() * math.pi * 2,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                if (_controller.isDismissed || _controller.isCompleted) {
                  return const SizedBox.shrink();
                }
                return CustomPaint(
                  painter: _ConfettiPainter(
                    progress: _controller.value,
                    particles: _particles,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfettiBurstLayer extends StatefulWidget {
  final VoidCallback onComplete;

  const _ConfettiBurstLayer({required this.onComplete});

  @override
  State<_ConfettiBurstLayer> createState() => _ConfettiBurstLayerState();
}

class _ConfettiBurstLayerState extends State<_ConfettiBurstLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_ConfettiParticle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onComplete();
        }
      });

    final rng = math.Random();
    const palette = <Color>[
      Color(0xFF00C896),
      Color(0xFFF59E0B),
      Color(0xFF007AFF),
      Color(0xFF8B5CF6),
      Color(0xFFFF2D55),
    ];
    _particles = List.generate(48, (i) {
      return _ConfettiParticle(
        startX: rng.nextDouble(),
        startY: -0.05 - (rng.nextDouble() * 0.25),
        velocityX: (rng.nextDouble() - 0.5) * 0.4,
        velocityY: 0.5 + rng.nextDouble() * 0.6,
        rotationSpeed: (rng.nextDouble() - 0.5) * 9.0,
        size: 6.5 + rng.nextDouble() * 5.5,
        color: palette[i % palette.length],
        shapeType: i % 3,
        swayPhase: rng.nextDouble() * math.pi * 2,
      );
    });

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _ConfettiPainter(
            progress: _controller.value,
            particles: _particles,
          ),
        );
      },
    );
  }
}

class _ConfettiParticle {
  final double startX;
  final double startY;
  final double velocityX;
  final double velocityY;
  final double rotationSpeed;
  final double size;
  final Color color;
  final int shapeType; // 0: ribbon, 1: circle, 2: diamond
  final double swayPhase;

  const _ConfettiParticle({
    required this.startX,
    required this.startY,
    required this.velocityX,
    required this.velocityY,
    required this.rotationSpeed,
    required this.size,
    required this.color,
    required this.shapeType,
    required this.swayPhase,
  });
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<_ConfettiParticle> particles;

  _ConfettiPainter({
    required this.progress,
    required this.particles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // Fade out smoothly during the last 25% of the animation
    final opacity = progress > 0.75
        ? ((1.0 - progress) / 0.25).clamp(0.0, 1.0)
        : 1.0;

    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      final sway = math.sin(progress * 8.0 + p.swayPhase) * 0.035;
      final nx = p.startX + (p.velocityX * progress) + sway;
      final ny = p.startY + (p.velocityY * progress) + (0.35 * progress * progress);

      if (ny < -0.1 || ny > 1.15) continue;

      final x = nx * size.width;
      final y = ny * size.height;

      paint.color = p.color.withValues(alpha: opacity);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * p.rotationSpeed);

      if (p.shapeType == 0) {
        // Ribbon rectangle
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size * 1.4,
              height: p.size * 0.65,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      } else if (p.shapeType == 1) {
        // Confetti dot
        canvas.drawCircle(Offset.zero, p.size * 0.5, paint);
      } else {
        // Diamond star
        final path = Path()
          ..moveTo(0, -p.size * 0.65)
          ..lineTo(p.size * 0.5, 0)
          ..lineTo(0, p.size * 0.65)
          ..lineTo(-p.size * 0.5, 0)
          ..close();
        canvas.drawPath(path, paint);
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

