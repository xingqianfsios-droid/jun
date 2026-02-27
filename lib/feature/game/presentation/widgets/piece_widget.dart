import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../domain/entities/piece.dart';
import '../../domain/enums/camp.dart';
import '../../domain/enums/piece_type.dart';

/// Renders a single chess piece on the board with 3D Y-axis flip animation.
///
/// When [isVisible] transitions from false to true, a Y-axis rotation
/// animation plays: the back side ("?") rotates away and the front side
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
      // Switch displayed face when rotation passes 90° (perpendicular to viewer).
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
    final size = widget.cellSize * 0.82;

    return AnimatedBuilder(
      animation: _flipAnimation,
      builder: (context, child) {
        final angle = _flipAnimation.value;
        // Apply perspective + Y-axis rotation.
        final transform = Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateY(angle);

        return Transform(
          transform: transform,
          alignment: Alignment.center,
          child: SizedBox(
            width: size,
            height: size,
            child: Container(
              decoration: BoxDecoration(
                color: _baseColor,
                borderRadius: BorderRadius.circular(size * 0.15),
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
                child: _showFront ? _revealed(size) : _hidden(size),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _revealed(double size) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.piece.type.displayName,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.20,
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
              fontSize: size * 0.16,
              fontWeight: FontWeight.bold,
            ),
          ),
        if (widget.piece.type == PieceType.mine)
          Text(
            '💣',
            style: TextStyle(fontSize: size * 0.14),
          ),
        if (widget.piece.type == PieceType.flag)
          Text(
            '🚩',
            style: TextStyle(fontSize: size * 0.14),
          ),
      ],
    );
  }

  Widget _hidden(double size) {
    return Text(
      '?',
      style: TextStyle(
        color: Colors.white54,
        fontSize: size * 0.35,
        fontWeight: FontWeight.bold,
      ),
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
