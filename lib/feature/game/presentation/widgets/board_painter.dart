import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../core/constants/board_constants.dart';
import '../../domain/entities/position.dart';

/// CustomPainter that draws the board background matching the reference design:
/// light wood texture, center-to-center road lines, camp diagonal connections,
/// railways, green camp circles, orange HQ markers, and selection highlights.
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
    _drawRoadLines(canvas, size);
    _drawCampDiagonals(canvas);
    _drawRailways(canvas);
    _drawCamps(canvas);
    _drawHeadquarters(canvas);
    _drawHighlights(canvas);
  }

  // ── Center of a cell ──────────────────────────────────────────────────
  Offset _center(int row, int col) =>
      Offset((col + 0.5) * cellSize, (row + 0.5) * cellSize);

  // ── Background ─────────────────────────────────────────────────────────

  void _drawWoodBackground(Canvas canvas, Size size) {
    // Light warm wood tone matching reference
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFFDEC9A0),
    );
    // Subtle wood grain
    final grain = Paint()
      ..color = const Color(0xFFCDB68A).withAlpha(50)
      ..strokeWidth = 0.8;
    for (int i = -20; i < 40; i++) {
      final x = i * 20.0;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height * 0.4, size.height),
        grain,
      );
    }
  }

  // ── Road lines (center-to-center connections) ─────────────────────────

  void _drawRoadLines(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = const Color(0xFF5D4037).withAlpha(180)
      ..strokeWidth = 1.2;

    // Horizontal roads: connect adjacent cells in each row
    for (int row = 0; row < BoardConstants.rows; row++) {
      for (int col = 0; col < BoardConstants.cols - 1; col++) {
        // Skip road across river (between row 5 and 6 is the gap,
        // but horizontal roads within a row are fine)
        canvas.drawLine(_center(row, col), _center(row, col + 1), roadPaint);
      }
    }

    // Vertical roads: connect adjacent cells in each column
    for (int col = 0; col < BoardConstants.cols; col++) {
      for (int row = 0; row < BoardConstants.rows - 1; row++) {
        // Skip vertical road across river gap (row 5 to row 6)
        if (row == 5) continue;
        canvas.drawLine(_center(row, col), _center(row + 1, col), roadPaint);
      }
    }
  }

  // ── Camp diagonal connections ─────────────────────────────────────────

  void _drawCampDiagonals(Canvas canvas) {
    final diagPaint = Paint()
      ..color = const Color(0xFF5D4037).withAlpha(180)
      ..strokeWidth = 1.2;

    for (final camp in BoardConstants.campCells) {
      final cc = _center(camp.row, camp.col);
      // Connect camp to all 4 diagonal neighbors if they exist
      for (final d in [
        [-1, -1],
        [-1, 1],
        [1, -1],
        [1, 1],
      ]) {
        final nr = camp.row + d[0];
        final nc = camp.col + d[1];
        if (BoardConstants.isValidPosition(nr, nc)) {
          canvas.drawLine(cc, _center(nr, nc), diagPaint);
        }
      }
    }
  }

  // ── Railways (铁路: 4dp black base + white dashed overlay) ────────────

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
      _drawDashedLine(
        canvas,
        _center(row, 0),
        _center(row, 4),
        blackBase,
        whiteDash,
      );
    }

    // Vertical railways: cols 0 and 4, rows 1–10
    for (final col in [0, 4]) {
      _drawDashedLine(
        canvas,
        _center(1, col),
        _center(5, col),
        blackBase,
        whiteDash,
      );
      _drawDashedLine(
        canvas,
        _center(6, col),
        _center(10, col),
        blackBase,
        whiteDash,
      );
    }
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint basePaint,
    Paint dashPaint,
  ) {
    // Black base
    canvas.drawLine(start, end, basePaint);

    // White dashes
    const dashLen = 6.0;
    const gapLen = 4.0;
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final totalLen = _distance(start, end);
    if (totalLen == 0) return;
    final ux = dx / totalLen;
    final uy = dy / totalLen;

    double d = 0;
    while (d < totalLen) {
      final segEnd = (d + dashLen).clamp(0.0, totalLen);
      canvas.drawLine(
        Offset(start.dx + ux * d, start.dy + uy * d),
        Offset(start.dx + ux * segEnd, start.dy + uy * segEnd),
        dashPaint,
      );
      d += dashLen + gapLen;
    }
  }

  double _distance(Offset a, Offset b) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    return math.sqrt(dx * dx + dy * dy);
  }

  // ── Camps (行营: green circle) ────────────────────────────────────────

  void _drawCamps(Canvas canvas) {
    // Fill with background color to "erase" lines passing through camp.
    final bgFill = Paint()
      ..color = const Color(0xFFDEC9A0)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = const Color(0xFF4CAF50)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    for (final pos in BoardConstants.campCells) {
      final center = _center(pos.row, pos.col);
      final r = cellSize * 0.28;
      // Mask out all lines through the camp area.
      canvas.drawCircle(center, r + 2, bgFill);
      // Draw the green stroke ring on top.
      canvas.drawCircle(center, r, strokePaint);
    }
  }

  // ── Headquarters (大本营: orange rectangle marker) ─────────────────────

  void _drawHeadquarters(Canvas canvas) {
    final allHq = [...BoardConstants.blueHqCells, ...BoardConstants.redHqCells];
    final fillPaint = Paint()
      ..color = const Color(0xFFE8A040)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = const Color(0xFFBF7830)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (final pos in allHq) {
      final center = _center(pos.row, pos.col);
      final w = cellSize * 0.22;
      final h = cellSize * 0.16;
      final rect = Rect.fromCenter(center: center, width: w, height: h);
      final rRect = RRect.fromRectAndRadius(rect, const Radius.circular(2));
      canvas.drawRRect(rRect, fillPaint);
      canvas.drawRRect(rRect, strokePaint);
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
