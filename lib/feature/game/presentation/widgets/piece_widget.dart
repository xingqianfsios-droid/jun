import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../domain/entities/piece.dart';
import '../../domain/enums/camp.dart';
import '../../domain/enums/piece_type.dart';

/// Renders a single chess piece on the board with 3D Y-axis flip animation.
///
/// When [isVisible] transitions from false to true, a Y-axis rotation
/// animation plays: the back side rotates away and the front side
/// (piece identity) rotates in.
class PieceWidget extends StatefulWidget {
  const PieceWidget({
    super.key,
    required this.piece,
    required this.cellSize,
    required this.isVisible,
  });

  final Piece piece;
  final double cellSize;
  final bool isVisible;

  @override
  State<PieceWidget> createState() => _PieceWidgetState();
}

class _PieceWidgetState extends State<PieceWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  late final Animation<double> _flipAnimation;
  bool _showFront = false;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _flipAnimation = Tween<double>(begin: 0, end: math.pi).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );

    // If already visible at creation, show front immediately.
    if (widget.isVisible) {
      _showFront = true;
    }

    _flipAnimation.addListener(() {
      // Switch displayed face when rotation passes 90°.
      final pastHalf = _flipAnimation.value >= math.pi / 2;
      if (pastHalf != _showFront) {
        setState(() => _showFront = pastHalf);
      }
    });
  }

  @override
  void didUpdateWidget(PieceWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Trigger flip animation when piece transitions from hidden → visible.
    if (!oldWidget.isVisible && widget.isVisible) {
      _flipController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pieceW = widget.cellSize * 0.72;
    final pieceH = widget.cellSize * 0.88;
    final cornerRadius = pieceW * 0.12;

    return AnimatedBuilder(
      animation: _flipAnimation,
      builder: (context, child) {
        final angle = _flipAnimation.value;
        final transform = Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateY(angle);

        return Transform(
          transform: transform,
          alignment: Alignment.center,
          child: SizedBox(
            width: pieceW,
            height: pieceH,
            child: Container(
              decoration: BoxDecoration(
                gradient: !_showFront
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF6D4C41), Color(0xFF4E342E)],
                      )
                    : null,
                color: _showFront ? _baseColor : null,
                borderRadius: BorderRadius.circular(cornerRadius),
                border: Border.all(color: _borderColor, width: 2.0),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 4,
                    offset: Offset(1, 2),
                  ),
                ],
              ),
              child: Center(
                child: _showFront
                    ? _revealed(pieceW, pieceH)
                    : _hidden(pieceW, pieceH),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _revealed(double w, double h) {
    final minDim = w < h ? w : h;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.piece.type.displayName,
          style: TextStyle(
            color: Colors.white,
            fontSize: minDim * 0.24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
          textAlign: TextAlign.center,
        ),
        if (widget.piece.type.rank != null)
          Text(
            '${widget.piece.type.rank}',
            style: TextStyle(
              color: const Color(0xFFFFD700),
              fontSize: minDim * 0.16,
              fontWeight: FontWeight.bold,
            ),
          ),
        if (widget.piece.type == PieceType.mine)
          Text(
            '💣',
            style: TextStyle(fontSize: minDim * 0.14),
          ),
        if (widget.piece.type == PieceType.flag)
          Text(
            '🚩',
            style: TextStyle(fontSize: minDim * 0.14),
          ),
      ],
    );
  }

  Widget _hidden(double w, double h) {
    return CustomPaint(
      size: Size(w, h),
      painter: const _PieceBackPainter(),
    );
  }

  Color get _baseColor {
    if (!_showFront) return const Color(0xFF5D4037);
    return widget.piece.camp == Camp.red
        ? const Color(0xFFC62828)
        : const Color(0xFF1565C0);
  }

  Color get _borderColor {
    if (!_showFront) return const Color(0xFFBCAAA4);
    return widget.piece.camp == Camp.red
        ? const Color(0xFFEF9A9A)
        : const Color(0xFF90CAF9);
  }
}

/// Decorative back-side painter: inner frame, diamond cross-hatch,
/// golden military star, and corner dots.
class _PieceBackPainter extends CustomPainter {
  const _PieceBackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final centerX = w / 2;
    final centerY = h / 2;
    final minDim = w < h ? w : h;

    // ── Inner border frame ──────────────────────────────────────────
    final framePaint = Paint()
      ..color = const Color(0xFFBCAAA4).withAlpha(120)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final inset = minDim * 0.10;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(inset, inset, w - inset * 2, h - inset * 2),
        Radius.circular(minDim * 0.06),
      ),
      framePaint,
    );

    // ── Diamond cross-hatch pattern ─────────────────────────────────
    final patternPaint = Paint()
      ..color = const Color(0xFF4E342E).withAlpha(80)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    final spacing = minDim * 0.18;
    for (double offset = -h; offset < w + h; offset += spacing) {
      canvas.drawLine(Offset(offset, 0), Offset(offset + h, h), patternPaint);
    }
    for (double offset = -h; offset < w + h; offset += spacing) {
      canvas.drawLine(Offset(offset + h, 0), Offset(offset, h), patternPaint);
    }

    // ── Central military star ───────────────────────────────────────
    final starRadius = minDim * 0.20;
    final innerRadius = starRadius * 0.42;
    const points = 5;

    final starPath = Path();
    for (int i = 0; i < points * 2; i++) {
      final r = i.isEven ? starRadius : innerRadius;
      final angle = (i * math.pi / points) - (math.pi / 2);
      final x = centerX + r * math.cos(angle);
      final y = centerY + r * math.sin(angle);
      if (i == 0) {
        starPath.moveTo(x, y);
      } else {
        starPath.lineTo(x, y);
      }
    }
    starPath.close();

    // Star glow
    canvas.drawCircle(
      Offset(centerX, centerY),
      starRadius * 1.3,
      Paint()
        ..color = const Color(0xFFFFD700).withAlpha(30)
        ..style = PaintingStyle.fill,
    );
    // Star fill
    canvas.drawPath(
      starPath,
      Paint()
        ..color = const Color(0xFFFFD700).withAlpha(100)
        ..style = PaintingStyle.fill,
    );
    // Star outline
    canvas.drawPath(
      starPath,
      Paint()
        ..color = const Color(0xFFFFD700).withAlpha(180)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // ── Corner dots ─────────────────────────────────────────────────
    final dotPaint = Paint()
      ..color = const Color(0xFFBCAAA4).withAlpha(100)
      ..style = PaintingStyle.fill;
    final dotR = minDim * 0.025;
    final dotInset = minDim * 0.16;
    for (final pos in [
      Offset(dotInset, dotInset),
      Offset(w - dotInset, dotInset),
      Offset(dotInset, h - dotInset),
      Offset(w - dotInset, h - dotInset),
    ]) {
      canvas.drawCircle(pos, dotR, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_PieceBackPainter old) => false;
}
