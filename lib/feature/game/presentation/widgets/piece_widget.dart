import 'package:flutter/material.dart';

import '../../domain/entities/piece.dart';
import '../../domain/enums/camp.dart';
import '../../domain/enums/piece_type.dart';

/// Renders a single chess piece on the board.
///
/// When [isVisible] is false (opponent's hidden piece) only the camp colour
/// and a "?" are shown.
class PieceWidget extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final size = cellSize * 0.82;
    return SizedBox(
      width: size,
      height: size,
      child: Container(
        decoration: BoxDecoration(
          color: _baseColor,
          shape: BoxShape.circle,
          border: Border.all(color: _borderColor, width: 2.0),
          boxShadow: const [
            BoxShadow(color: Colors.black54, blurRadius: 4, offset: Offset(1, 2)),
          ],
        ),
        child: Center(child: isVisible ? _revealed(size) : _hidden(size)),
      ),
    );
  }

  Widget _revealed(double size) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          piece.type.displayName,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.20,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
          textAlign: TextAlign.center,
        ),
        if (piece.type.rank != null)
          Text(
            '${piece.type.rank}',
            style: TextStyle(
              color: const Color(0xFFFFD700),
              fontSize: size * 0.16,
              fontWeight: FontWeight.bold,
            ),
          ),
        if (piece.type == PieceType.mine)
          Text(
            '💣',
            style: TextStyle(fontSize: size * 0.14),
          ),
        if (piece.type == PieceType.flag)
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

  Color get _baseColor =>
      piece.camp == Camp.red
          ? const Color(0xFFC62828)
          : const Color(0xFF1565C0);

  Color get _borderColor =>
      piece.camp == Camp.red
          ? const Color(0xFFEF9A9A)
          : const Color(0xFF90CAF9);
}



