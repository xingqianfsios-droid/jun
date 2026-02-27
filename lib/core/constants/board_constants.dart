import '../../feature/game/domain/entities/position.dart';

/// Static board-layout definitions for the 5×12 军棋 board.
///
/// Column indices: 0–4 (left to right).
/// Row indices:    0–11 (top = Blue side, bottom = Red side).
/// River is a visual separator between rows 5 and 6 (no cells occupied).
class BoardConstants {
  BoardConstants._();

  static const int rows = 12;
  static const int cols = 5;

  // ── Camp cells (行营 – a piece here cannot be attacked) ────────────────
  static final Set<Position> campCells = {
    // Blue side
    const Position(2, 1),
    const Position(2, 3),
    const Position(3, 2),
    const Position(4, 1),
    const Position(4, 3),
    // Red side
    const Position(7, 1),
    const Position(7, 3),
    const Position(8, 2),
    const Position(9, 1),
    const Position(9, 3),
  };

  // ── Headquarters cells (大本营 – flag must start here) ─────────────────
  static final Set<Position> blueHqCells = {
    const Position(0, 1),
    const Position(0, 3),
  };

  static final Set<Position> redHqCells = {
    const Position(11, 1),
    const Position(11, 3),
  };

  // ── Railway cells (铁路) ────────────────────────────────────────────────
  static final Set<Position> railwayCells = {
    // Row 1 horizontal
    const Position(1, 0),
    const Position(1, 1),
    const Position(1, 2),
    const Position(1, 3),
    const Position(1, 4),
    // Row 5 horizontal
    const Position(5, 0),
    const Position(5, 1),
    const Position(5, 2),
    const Position(5, 3),
    const Position(5, 4),
    // Row 6 horizontal
    const Position(6, 0),
    const Position(6, 1),
    const Position(6, 2),
    const Position(6, 3),
    const Position(6, 4),
    // Row 10 horizontal
    const Position(10, 0),
    const Position(10, 1),
    const Position(10, 2),
    const Position(10, 3),
    const Position(10, 4),
    // Col 0 vertical (rows 2–4, 7–9; rows 1,5,6,10 already in horizontal)
    const Position(2, 0),
    const Position(3, 0),
    const Position(4, 0),
    const Position(7, 0),
    const Position(8, 0),
    const Position(9, 0),
    // Col 4 vertical (rows 2–4, 7–9; rows 1,5,6,10 already in horizontal)
    const Position(2, 4),
    const Position(3, 4),
    const Position(4, 4),
    const Position(7, 4),
    const Position(8, 4),
    const Position(9, 4),
  };

  // ── Diagonal directions (used for camp connections) ────────────────────
  static const List<Position> diagonalDirections = [
    Position(-1, -1),
    Position(-1, 1),
    Position(1, -1),
    Position(1, 1),
  ];

  /// Returns camp cells diagonally adjacent to [pos].
  static List<Position> diagonalCampNeighbors(Position pos) {
    if (!isCamp(pos)) return const [];
    return [
      for (final d in diagonalDirections)
        if (isCamp(Position(pos.row + d.row, pos.col + d.col)))
          Position(pos.row + d.row, pos.col + d.col),
    ];
  }

  // ── Helpers ─────────────────────────────────────────────────────────────

  /// Returns true when [row]/[col] is within the board bounds.
  static bool isValidPosition(int row, int col) {
    return row >= 0 && row < rows && col >= 0 && col < cols;
  }

  static bool isCamp(Position pos) => campCells.contains(pos);
  static bool isBlueHq(Position pos) => blueHqCells.contains(pos);
  static bool isRedHq(Position pos) => redHqCells.contains(pos);
  static bool isHq(Position pos) => isBlueHq(pos) || isRedHq(pos);
  static bool isRailway(Position pos) => railwayCells.contains(pos);

  /// All valid placement positions for the Blue side (rows 0–5, excluding camps).
  static List<Position> get blueValidPositions => [
        for (int row = 0; row <= 5; row++)
          for (int col = 0; col < cols; col++)
            if (!isCamp(Position(row, col))) Position(row, col),
      ];

  /// All valid placement positions for the Red side (rows 6–11, excluding camps).
  static List<Position> get redValidPositions => [
        for (int row = 6; row <= 11; row++)
          for (int col = 0; col < cols; col++)
            if (!isCamp(Position(row, col))) Position(row, col),
      ];

  /// All 50 valid placement positions across the entire board (excluding camps).
  static List<Position> get allValidPositions => [
        for (int row = 0; row < rows; row++)
          for (int col = 0; col < cols; col++)
            if (!isCamp(Position(row, col))) Position(row, col),
      ];
}
