import 'dart:collection';

import '../../../core/constants/board_constants.dart';
import '../domain/entities/piece.dart';
import '../domain/entities/position.dart';
import '../domain/enums/piece_type.dart';

/// Calculates legal moves for a piece given the current board state.
class MoveValidator {
  MoveValidator._();

  static const List<Position> _directions = [
    Position(-1, 0),
    Position(1, 0),
    Position(0, -1),
    Position(0, 1),
  ];

  /// Returns all positions that [piece] can legally move to or attack.
  static List<Position> getValidMoves(Piece piece, List<Piece> allPieces) {
    if (!piece.type.canMove) return const [];

    // Build a fast lookup: position → piece (alive only).
    final Map<Position, Piece> occupied = {
      for (final p in allPieces)
        if (p.isAlive) p.position: p,
    };

    final Set<Position> moves = {};

    _addOrthogonalMoves(piece, occupied, moves);

    if (BoardConstants.isRailway(piece.position)) {
      if (piece.type == PieceType.engineer) {
        _addEngineerRailwayMoves(piece, occupied, moves);
      } else {
        _addStraightRailwayMoves(piece, occupied, moves);
      }
    }

    return moves.toList();
  }

  // ── One-step orthogonal movement ─────────────────────────────────────

  static void _addOrthogonalMoves(
    Piece piece,
    Map<Position, Piece> occupied,
    Set<Position> moves,
  ) {
    for (final dir in _directions) {
      final target = Position(
        piece.position.row + dir.row,
        piece.position.col + dir.col,
      );
      if (!BoardConstants.isValidPosition(target.row, target.col)) continue;

      final occupant = occupied[target];
      if (occupant == null) {
        moves.add(target);
      } else if (occupant.camp != piece.camp &&
          !BoardConstants.isCamp(target)) {
        moves.add(target);
      }
    }
  }

  // ── Straight railway sliding (non-engineer pieces) ─────────────────

  static void _addStraightRailwayMoves(
    Piece piece,
    Map<Position, Piece> occupied,
    Set<Position> moves,
  ) {
    for (final dir in _directions) {
      var current = Position(
        piece.position.row + dir.row,
        piece.position.col + dir.col,
      );

      while (BoardConstants.isValidPosition(current.row, current.col) &&
          BoardConstants.isRailway(current)) {
        final occupant = occupied[current];

        if (occupant == null) {
          moves.add(current);
          current = Position(current.row + dir.row, current.col + dir.col);
        } else if (occupant.camp != piece.camp &&
            !BoardConstants.isCamp(current)) {
          moves.add(current);
          break;
        } else {
          break;
        }
      }
    }
  }

  // ── Engineer BFS railway movement (can turn corners) ───────────────

  static void _addEngineerRailwayMoves(
    Piece piece,
    Map<Position, Piece> occupied,
    Set<Position> moves,
  ) {
    final visited = <Position>{piece.position};
    final queue = Queue<Position>();
    queue.add(piece.position);

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();

      for (final dir in _directions) {
        final next = Position(
          current.row + dir.row,
          current.col + dir.col,
        );

        if (!BoardConstants.isValidPosition(next.row, next.col)) continue;
        if (!BoardConstants.isRailway(next)) continue;
        if (visited.contains(next)) continue;

        visited.add(next);

        final occupant = occupied[next];
        if (occupant == null) {
          // Empty railway cell — can pass through and continue.
          moves.add(next);
          queue.add(next);
        } else if (occupant.camp != piece.camp &&
            !BoardConstants.isCamp(next)) {
          // Enemy piece not in camp — can attack but stop here.
          moves.add(next);
        }
        // Own piece or protected camp — blocked, don't continue.
      }
    }
  }
}
