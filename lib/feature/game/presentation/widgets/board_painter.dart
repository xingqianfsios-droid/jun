import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../core/constants/board_constants.dart';
import '../../domain/entities/position.dart';

/// CustomPainter that draws the board background:
/// wood texture, decorative river, railways, camps, headquarters and highlights.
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

  // ── Decorative river between rows 5 and 6 ──────────────────────────────

  void _drawRiver(Canvas canvas, Size size) {
    final riverY = cellSize * 6; // boundary between row 5 and row 6
    final bandHeight = cellSize * 0.3;

    // Light blue band
    canvas.drawRect(
      Rect.fromLTWH(0, riverY - bandHeight / 2, size.width, bandHeight),
      Paint()..color = const Color(0xFF1565C0).withAlpha(60),
    );

    // Wavy line
    final wavePaint = Paint()
      ..color = const Color(0xFF1565C0).withAlpha(140)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(0, riverY);
    for (double x = 0; x <= size.width; x += 4) {
      path.lineTo(x, riverY + math.sin(x / 12) * 3);
    }
    canvas.drawPath(path, wavePaint);

    // "楚河 汉界" text
    final textPainter = TextPainter(
      text: TextSpan(
        text: '楚  河          汉  界',
        style: TextStyle(
          color: const Color(0xFF1565C0).withAlpha(120),
          fontSize: cellSize * 0.22,
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (size.width - textPainter.width) / 2,
        riverY - textPainter.height / 2,
      ),
    );
  }

  // ── Grid lines (公路线 1.5dp) ─────────────────────────────────────────

  void _drawGridLines(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF5D4037).withAlpha(150)
      ..strokeWidth = 1.5;

    // Horizontal lines
    for (int row = 0; row <= BoardConstants.rows; row++) {
      canvas.drawLine(
        Offset(0, row * cellSize),
        Offset(size.width, row * cellSize),
        linePaint,
      );
    }

    // Vertical lines
    for (int col = 0; col <= BoardConstants.cols; col++) {
      canvas.drawLine(
        Offset(col * cellSize, 0),
        Offset(col * cellSize, size.height),
        linePaint,
      );
    }
  }

  // ── Railways (铁路: 4.0dp black base + white dashed overlay) ──────────

  void _drawRailways(Canvas canvas) {
    final blackBase = Paint()
      ..color = Colors.black
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.butt;

    final whiteDash = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.butt;

    // Horizontal railways: rows 1, 5, 6, 10
    for (final row in [1, 5, 6, 10]) {
      _drawHorizRailway(canvas, row, blackBase, whiteDash);
    }

    // Vertical railways: cols 0 and 4, rows 1–10 continuous
    for (final col in [0, 4]) {
      _drawVertRailway(canvas, col, 1, 10, blackBase, whiteDash);
    }
  }

  void _drawHorizRailway(
      Canvas canvas, int row, Paint basePaint, Paint dashPaint) {
    final y = (row + 0.5) * cellSize;
    final startX = 0.5 * cellSize;
    final endX = (BoardConstants.cols - 0.5) * cellSize;

    // Black base line
    canvas.drawLine(Offset(startX, y), Offset(endX, y), basePaint);

    // White dashes
    const dashLen = 6.0;
    const gapLen = 4.0;
    double x = startX;
    while (x < endX) {
      final end = (x + dashLen).clamp(startX, endX);
      canvas.drawLine(Offset(x, y), Offset(end, y), dashPaint);
      x += dashLen + gapLen;
    }
  }

  void _drawVertRailway(Canvas canvas, int col, int startRow, int endRow,
      Paint basePaint, Paint dashPaint) {
    final x = (col + 0.5) * cellSize;
    final startY = (startRow + 0.5) * cellSize;
    final endY = (endRow + 0.5) * cellSize;

    // Black base line
    canvas.drawLine(Offset(x, startY), Offset(x, endY), basePaint);

    // White dashes
    const dashLen = 6.0;
    const gapLen = 4.0;
    double y = startY;
    while (y < endY) {
      final end = (y + dashLen).clamp(startY, endY);
      canvas.drawLine(Offset(x, y), Offset(x, end), dashPaint);
      y += dashLen + gapLen;
    }
  }

  // ── Camps (行营: green circle) ────────────────────────────────────────

  void _drawCamps(Canvas canvas) {
    final fillPaint = Paint()
      ..color = const Color(0xFF00C853).withAlpha(30)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = const Color(0xFF00C853).withAlpha(200)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final crossPaint = Paint()
      ..color = const Color(0xFF00C853).withAlpha(100)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    for (final pos in BoardConstants.campCells) {
      final center = Offset(
        (pos.col + 0.5) * cellSize,
        (pos.row + 0.5) * cellSize,
      );
      final r = cellSize * 0.35;

      // Subtle filled background
      canvas.drawCircle(center, r, fillPaint);

      // Diagonal cross lines (traditional camp X pattern)
      final d = r * 0.65;
      canvas.drawLine(
        Offset(center.dx - d, center.dy - d),
        Offset(center.dx + d, center.dy + d),
        crossPaint,
      );
      canvas.drawLine(
        Offset(center.dx + d, center.dy - d),
        Offset(center.dx - d, center.dy + d),
        crossPaint,
      );

      // Green stroke ring
      canvas.drawCircle(center, r, strokePaint);
    }
  }

  // ── Headquarters (大本营: shield outline) ─────────────────────────────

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
    final cornerRadius = Radius.circular(cellSize * 0.1);

    if (selectedPosition != null) {
      final rRect =
          RRect.fromRectAndRadius(_cellRect(selectedPosition!), cornerRadius);
      canvas.drawRRect(
        rRect,
        Paint()..color = const Color(0xFFFFD700).withAlpha(50),
      );
      canvas.drawRRect(
        rRect,
        Paint()
          ..color = const Color(0xFFFFD700).withAlpha(200)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    final moveFill = Paint()..color = const Color(0xFF00E676).withAlpha(40);
    final moveBorder = Paint()
      ..color = const Color(0xFF00E676).withAlpha(160)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (final pos in validMovePositions) {
      final rRect = RRect.fromRectAndRadius(_cellRect(pos), cornerRadius);
      canvas.drawRRect(rRect, moveFill);
      canvas.drawRRect(rRect, moveBorder);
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
      !_listEquals(old.validMovePositions, validMovePositions);

  static bool _listEquals(List<Position> a, List<Position> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
