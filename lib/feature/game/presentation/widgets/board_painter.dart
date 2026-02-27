import 'package:flutter/material.dart';

import '../../../../core/constants/board_constants.dart';
import '../../domain/entities/position.dart';

/// CustomPainter that draws the board background:
/// wood texture, river, railways, camps, headquarters and highlights.
class BoardPainter extends CustomPainter {
  const BoardPainter({
    required this.cellSize,
    required this.selectedPosition,
    required this.validMovePositions,
  });

  final double cellSize;
  final Position? selectedPosition;
  final List<Position> validMovePositions;

  @override
  void paint(Canvas canvas, Size size) {
    _drawWoodBackground(canvas, size);
    _drawRiver(canvas, size);
    _drawGridLines(canvas, size);
    _drawRailways(canvas);
    _drawCamps(canvas);
    _drawHeadquarters(canvas);
    _drawHighlights(canvas);
  }

  // ── Background ─────────────────────────────────────────────────────────

  void _drawWoodBackground(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFFD4A66A),
    );
    // Subtle diagonal wood grain.
    final grain = Paint()
      ..color = const Color(0xFFBE8A3D).withAlpha(60)
      ..strokeWidth = 1.2;
    for (int i = -20; i < 40; i++) {
      final x = i * 18.0;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height * 0.5, size.height),
        grain,
      );
    }
  }

  // ── River / mountain zone (rows 5–6) ──────────────────────────────────

  void _drawRiver(Canvas canvas, Size size) {
    final riverTop = cellSize * 5;
    final riverHeight = cellSize * 2;

    // Blue river base.
    canvas.drawRect(
      Rect.fromLTWH(0, riverTop, size.width, riverHeight),
      Paint()..color = const Color(0xFF1565C0).withAlpha(180),
    );

    // Mountain cells (dark brown overlay).
    final mountainPaint = Paint()..color = const Color(0xFF4E342E);
    for (final pos in BoardConstants.mountainCells) {
      canvas.drawRect(
        Rect.fromLTWH(
          pos.col * cellSize,
          pos.row * cellSize,
          cellSize,
          cellSize,
        ),
        mountainPaint,
      );
      _drawMountainSymbol(canvas, pos);
    }

    // Bridge planks at passable cells.
    final bridgePaint = Paint()
      ..color = const Color(0xFF8D6E63)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (final pos in BoardConstants.bridgeCells) {
      final l = pos.col * cellSize + 4;
      final t = pos.row * cellSize + 4;
      final r = l + cellSize - 8;
      final b = t + cellSize - 8;
      canvas.drawRect(Rect.fromLTRB(l, t, r, b), bridgePaint);
      // Horizontal planks.
      for (int k = 1; k <= 3; k++) {
        final y = t + (b - t) * k / 4;
        canvas.drawLine(Offset(l, y), Offset(r, y), bridgePaint);
      }
    }
  }

  void _drawMountainSymbol(Canvas canvas, Position pos) {
    final cx = pos.col * cellSize + cellSize / 2;
    final cy = pos.row * cellSize + cellSize / 2;
    final r = cellSize * 0.22;
    final paint = Paint()..color = const Color(0xFF6D4C41);
    final path = Path()
      ..moveTo(cx, cy - r)
      ..lineTo(cx + r, cy + r * 0.6)
      ..lineTo(cx - r, cy + r * 0.6)
      ..close();
    canvas.drawPath(path, paint);
  }

  // ── Grid lines ─────────────────────────────────────────────────────────

  void _drawGridLines(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF5D4037).withAlpha(120)
      ..strokeWidth = 0.7;

    // Horizontal lines – skip rows inside the river zone (5–6).
    for (int row = 0; row <= BoardConstants.rows; row++) {
      if (row == 5 || row == 6 || row == 7) continue;
      canvas.drawLine(
        Offset(0, row * cellSize),
        Offset(size.width, row * cellSize),
        linePaint,
      );
    }

    // Vertical lines – split at river.
    for (int col = 0; col <= BoardConstants.cols; col++) {
      canvas.drawLine(
        Offset(col * cellSize, 0),
        Offset(col * cellSize, cellSize * 5),
        linePaint,
      );
      canvas.drawLine(
        Offset(col * cellSize, cellSize * 7),
        Offset(col * cellSize, size.height),
        linePaint,
      );
    }
  }

  // ── Railways ───────────────────────────────────────────────────────────

  void _drawRailways(Canvas canvas) {
    final trackPaint = Paint()
      ..color = const Color(0xFFFFD700)
      ..strokeWidth = 3.5;

    // Horizontal railways.
    _drawHorizRailway(canvas, 1, trackPaint);
    _drawHorizRailway(canvas, 10, trackPaint);

    // Vertical railways (two segments per side, split at river).
    _drawVertRailway(canvas, 0, 1, 4, trackPaint);
    _drawVertRailway(canvas, 0, 7, 10, trackPaint);
    _drawVertRailway(canvas, 4, 1, 4, trackPaint);
    _drawVertRailway(canvas, 4, 7, 10, trackPaint);
  }

  void _drawHorizRailway(Canvas canvas, int row, Paint paint) {
    final y = (row + 0.5) * cellSize;
    canvas.drawLine(Offset(0, y), Offset(cellSize * 5, y), paint);
    _drawRailTies(canvas, row, true, paint);
  }

  void _drawVertRailway(
    Canvas canvas,
    int col,
    int startRow,
    int endRow,
    Paint paint,
  ) {
    final x = (col + 0.5) * cellSize;
    canvas.drawLine(
      Offset(x, startRow * cellSize),
      Offset(x, (endRow + 1) * cellSize),
      paint,
    );
    _drawRailTies(canvas, col, false, paint);
  }

  void _drawRailTies(Canvas canvas, int idx, bool horizontal, Paint paint) {
    final tiePaint = Paint()
      ..color = const Color(0xFFB8860B)
      ..strokeWidth = 2.0;
    if (horizontal) {
      // Ties along a horizontal railway row.
      for (int col = 0; col < 5; col++) {
        final x = (col + 0.5) * cellSize;
        final y = (idx + 0.5) * cellSize;
        canvas.drawLine(Offset(x, y - 5), Offset(x, y + 5), tiePaint);
      }
    }
  }

  // ── Camps ──────────────────────────────────────────────────────────────

  void _drawCamps(Canvas canvas) {
    final campPaint = Paint()
      ..color = const Color(0xFF00C853)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (final pos in BoardConstants.campCells) {
      canvas.drawCircle(
        Offset((pos.col + 0.5) * cellSize, (pos.row + 0.5) * cellSize),
        cellSize * 0.35,
        campPaint,
      );
    }
  }

  // ── Headquarters ───────────────────────────────────────────────────────

  void _drawHeadquarters(Canvas canvas) {
    _drawHqSet(canvas, BoardConstants.blueHqCells, const Color(0xFF1565C0));
    _drawHqSet(canvas, BoardConstants.redHqCells, const Color(0xFFC62828));
  }

  void _drawHqSet(Canvas canvas, Set<Position> cells, Color color) {
    final outerPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final innerPaint = Paint()
      ..color = color.withAlpha(50)
      ..style = PaintingStyle.fill;

    for (final pos in cells) {
      final center =
          Offset((pos.col + 0.5) * cellSize, (pos.row + 0.5) * cellSize);
      final r = cellSize * 0.38;
      canvas.drawRect(
        Rect.fromCenter(center: center, width: r * 2, height: r * 2),
        outerPaint,
      );
      canvas.drawRect(
        Rect.fromCenter(center: center, width: r * 2, height: r * 2),
        innerPaint,
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: center,
          width: r * 1.1,
          height: r * 1.1,
        ),
        outerPaint,
      );
    }
  }

  // ── Selection / valid-move highlights ────────────────────────────────

  void _drawHighlights(Canvas canvas) {
    if (selectedPosition != null) {
      canvas.drawRect(
        _cellRect(selectedPosition!),
        Paint()..color = const Color(0xFFFFFF00).withAlpha(80),
      );
      // Pulsing border
      canvas.drawRect(
        _cellRect(selectedPosition!),
        Paint()
          ..color = const Color(0xFFFFD700)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0,
      );
    }

    final moveFill = Paint()..color = const Color(0xFF00E676).withAlpha(70);
    final moveBorder = Paint()
      ..color = const Color(0xFF00E676)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (final pos in validMovePositions) {
      canvas.drawRect(_cellRect(pos), moveFill);
      canvas.drawRect(_cellRect(pos), moveBorder);
    }
  }

  Rect _cellRect(Position pos) => Rect.fromLTWH(
    pos.col * cellSize,
    pos.row * cellSize,
    cellSize,
    cellSize,
  );

  @override
  bool shouldRepaint(BoardPainter old) =>
      old.cellSize != cellSize ||
      old.selectedPosition != selectedPosition ||
      old.validMovePositions != validMovePositions;
}



