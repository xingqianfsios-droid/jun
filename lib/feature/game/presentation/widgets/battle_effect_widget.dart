import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/entities/position.dart';

/// Displays an expanding impact flash at the given board [position].
///
/// The effect auto-plays once (600 ms) and consists of:
///  1. A golden expanding ring
///  2. A bright central flash (first 40% of animation)
///  3. Eight radiating spark lines
class BattleEffectWidget extends StatefulWidget {
  const BattleEffectWidget({
    super.key,
    required this.position,
    required this.cellSize,
  });

  final Position position;
  final double cellSize;

  @override
  State<BattleEffectWidget> createState() => _BattleEffectWidgetState();
}

class _BattleEffectWidgetState extends State<BattleEffectWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.position.col * widget.cellSize;
    final top = widget.position.row * widget.cellSize;

    return Positioned(
      left: left,
      top: top,
      width: widget.cellSize,
      height: widget.cellSize,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _ClashPainter(progress: _controller.value),
            );
          },
        ),
      ),
    );
  }
}

class _ClashPainter extends CustomPainter {
  _ClashPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width * 0.6;

    // ── Expanding golden ring ──────────────────────────────────────────
    final ringRadius = maxRadius * progress;
    final ringOpacity = (1.0 - progress).clamp(0.0, 1.0);

    final ringPaint = Paint()
      ..color = const Color(0xFFFFD700).withValues(alpha: ringOpacity * 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0 * (1.0 - progress);

    canvas.drawCircle(center, ringRadius, ringPaint);

    // ── Central flash (first 40%) ──────────────────────────────────────
    if (progress < 0.4) {
      final flashT = progress / 0.4;
      final flashOpacity = (1.0 - flashT).clamp(0.0, 1.0);
      final flashRadius = maxRadius * 0.3 * (1.0 - flashT * 0.5);

      final flashPaint = Paint()
        ..color = Colors.white.withValues(alpha: flashOpacity * 0.8)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(center, flashRadius, flashPaint);
    }

    // ── Radiating spark lines ──────────────────────────────────────────
    const sparkCount = 8;
    final sparkStart = maxRadius * 0.15;
    final sparkLength = maxRadius * 0.4 * progress;
    final sparkOpacity = (1.0 - progress).clamp(0.0, 1.0);

    for (int i = 0; i < sparkCount; i++) {
      final angle = (i / sparkCount) * 2 * math.pi + progress * math.pi * 0.25;

      final sx = center.dx + math.cos(angle) * sparkStart;
      final sy = center.dy + math.sin(angle) * sparkStart;
      final ex = center.dx + math.cos(angle) * (sparkStart + sparkLength);
      final ey = center.dy + math.sin(angle) * (sparkStart + sparkLength);

      final sparkPaint = Paint()
        ..color = const Color(0xFFFFD700).withValues(alpha: sparkOpacity * 0.8)
        ..strokeWidth = 2.0 * (1.0 - progress)
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(Offset(sx, sy), Offset(ex, ey), sparkPaint);
    }
  }

  @override
  bool shouldRepaint(_ClashPainter old) => old.progress != progress;
}
