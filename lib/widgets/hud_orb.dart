import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/skypilot_theme.dart';

/// Animated rotating futuristic core orb matching SKYPILOT AI Desktop HUD.
class HudOrb extends StatefulWidget {
  final String state;
  final double size;

  const HudOrb({super.key, this.state = 'IDLE', this.size = 156});

  @override
  State<HudOrb> createState() => _HudOrbState();
}

class _HudOrbState extends State<HudOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _accentFor(String state) {
    switch (state.toUpperCase()) {
      case 'LISTENING':
        return SkyColors.green;
      case 'THINKING':
        return SkyColors.amber;
      case 'ACTING':
        return SkyColors.orange;
      case 'SPEAKING':
        return const Color(0xFF38F9D7);
      case 'STOPPED':
        return SkyColors.red;
      default:
        return SkyColors.cyan;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accentFor(widget.state);
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) => SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(widget.size),
              painter: _HudOrbPainter(
                progress: _controller.value,
                accent: accent,
                active: widget.state != 'IDLE',
              ),
            ),
            Text(
              widget.state.toUpperCase(),
              style: TextStyle(
                color: accent,
                fontSize: widget.size * 0.085,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HudOrbPainter extends CustomPainter {
  final double progress;
  final Color accent;
  final bool active;

  _HudOrbPainter({
    required this.progress,
    required this.accent,
    required this.active,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;
    final angle = progress * 2 * math.pi * (active ? 2.0 : 1.0);
    final pulse = 0.5 + 0.5 * math.sin(progress * 2 * math.pi * 2);

    // Ambient radial glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: 0.25 + (active ? pulse * 0.18 : 0.06)),
          accent.withValues(alpha: 0.04),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.15));
    canvas.drawCircle(center, radius * 1.15, glowPaint);

    // Outer thin ring
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = accent.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // 3 rotating arc segments
    final arcPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    final rect2 = Rect.fromCircle(center: center, radius: radius * 0.84);
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(rect2, angle + i * (2 * math.pi / 3), math.pi / 3.2, false, arcPaint);
    }

    // Counter-rotating dashed inner ring
    final dashPaint = Paint()
      ..color = accent.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final rect3 = Rect.fromCircle(center: center, radius: radius * 0.66);
    const segments = 18;
    for (var i = 0; i < segments; i++) {
      if (i.isEven) {
        canvas.drawArc(
          rect3,
          -angle * 1.3 + i * (2 * math.pi / segments),
          (2 * math.pi / segments) * 0.55,
          false,
          dashPaint,
        );
      }
    }

    // Inner core
    final coreR = radius * (0.42 + (active ? pulse * 0.04 : 0));
    canvas.drawCircle(
      center,
      coreR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF022638),
            accent.withValues(alpha: 0.22),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: coreR)),
    );
  }

  @override
  bool shouldRepaint(covariant _HudOrbPainter old) =>
      old.progress != progress || old.accent != accent || old.active != active;
}
