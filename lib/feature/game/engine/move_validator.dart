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

    _addOrthogonalMoves(piece, occupied, moves, allPieces);

    if (BoardConstants.isRailway(piece.position)) {
      if (piece.type == PieceType.engineer) {
        _addEngineerRailwayMoves(piece, occupied, moves, allPieces);
      } else {
        _addStraightRailwayMoves(piece, occupied, moves, allPieces);
      }
    }

    // Camp-to-camp jumping (diagonal connections between camp cells).
    _addCampJumpMoves(piece, occupied, moves);

    return moves.toList();
  }

  // ── Attack legality check ───────────────────────────────────────────

  /// Whether [attacker] is allowed to voluntarily move onto [defender].
  ///
  /// Rules:
  /// - Unrevealed defender → always allowed (hidden information).
  /// - Flag is protected while any mine of its camp is alive.
  /// - Bomb → can attack anyone (mutual destruction), except mine-protected flag.
  /// - Engineer vs mine → allowed (engineer wins).
  /// - Other vs revealed mine → blocked (mine wins, so can't voluntarily attack).
  /// - Defender is bomb → allowed.
  /// - Ranked combat → only if attacker rank >= defender rank.
  static bool _canAttack(
    Piece attacker,
    Piece defender,
    List<Piece> allPieces,
  ) {
    if (attacker.camp == defender.camp) return false;

    // Bomb always causes mutual destruction.
    if (attacker.type == PieceType.bomb) return true;

    // Flag is protected while its camp still has live mines (even if unrevealed).
    if (defender.type == PieceType.flag) {
      final minesAlive = allPieces.any(
        (p) => p.camp == defender.camp && p.type == PieceType.mine && p.isAlive,
      );
      return !minesAlive;
    }

    // Unrevealed defender (non-flag) → always allowed (hidden information).
    if (!defender.isRevealed) return true;

    if (attacker.type == PieceType.engineer &&
        defender.type == PieceType.mine) {
      return true;
    }

    if (defender.type == PieceType.mine) return false;
    if (defender.type == PieceType.bomb) return true;

    final attackRank = attacker.type.rank;
    final defendRank = defender.type.rank;
    if (attackRank != null && defendRank != null) {
      return attackRank >= defendRank;
    }

    return true;
  }

  // ── One-step orthogonal + diagonal-camp movement ────────────────────

  static void _addOrthogonalMoves(
    Piece piece,
    Map<Position, Piece> occupied,
    Set<Position> moves,
    List<Piece> allPieces,
  ) {
    // Cardinal directions (always).
    for (final dir in _directions) {
      final target = Position(
        piece.position.row + dir.row,
        piece.position.col + dir.col,
      );
      if (!BoardConstants.isValidPosition(target.row, target.col)) continue;

      // River crossing: only cols 0, 2, 4 connect rows 5 and 6.
      if (_isCrossRiver(piece.position, target)) continue;

      final occupant = occupied[target];
      if (occupant == null) {
        moves.add(target);
      } else if (occupant.camp != piece.camp &&
          !BoardConstants.isCamp(target) &&
          _canAttack(piece, occupant, allPieces)) {
        moves.add(target);
      }
    }

    // Diagonal directions: only when source or target is a camp.
    if (BoardConstants.isCamp(piece.position)) {
      // Piece is in camp → can move diagonally to any adjacent cell.
      for (final dir in BoardConstants.diagonalDirections) {
        final target = Position(
          piece.position.row + dir.row,
          piece.position.col + dir.col,
        );
        if (!BoardConstants.isValidPosition(target.row, target.col)) continue;

        final occupant = occupied[target];
        if (occupant == null) {
          moves.add(target);
        } else if (occupant.camp != piece.camp &&
            !BoardConstants.isCamp(target) &&
            _canAttack(piece, occupant, allPieces)) {
          moves.add(target);
        }
      }
    } else {
      // Piece is NOT in camp → can only move diagonally INTO a camp.
      for (final dir in BoardConstants.diagonalDirections) {
        final target = Position(
          piece.position.row + dir.row,
          piece.position.col + dir.col,
        );
        if (!BoardConstants.isValidPosition(target.row, target.col)) continue;
        if (!BoardConstants.isCamp(target)) continue;

        final occupant = occupied[target];
        if (occupant == null) {
          moves.add(target);
        }
        // Cannot attack a piece in camp, so only add if empty.
      }
    }
  }

  // ── Straight railway sliding (non-engineer pieces) ─────────────────

  static void _addStraightRailwayMoves(
    Piece piece,
    Map<Position, Piece> occupied,
    Set<Position> moves,
    List<Piece> allPieces,
  ) {
    for (final dir in _directions) {
      var current = Position(
        piece.position.row + dir.row,
        piece.position.col + dir.col,
      );

      while (BoardConstants.isValidPosition(current.row, current.col) &&
          BoardConstants.isRailway(current)) {
        // River crossing: only cols 0, 2, 4 connect rows 5 and 6.
        final prev = Position(current.row - dir.row, current.col - dir.col);
        if (_isCrossRiver(prev, current)) break;

        final occupant = occupied[current];

        if (occupant == null) {
          moves.add(current);
          current = Position(current.row + dir.row, current.col + dir.col);
        } else if (occupant.camp != piece.camp &&
            !BoardConstants.isCamp(current) &&
            _canAttack(piece, occupant, allPieces)) {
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
    List<Piece> allPieces,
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
        if (_isCrossRiver(current, next)) continue;
        if (visited.contains(next)) continue;

        visited.add(next);

        final occupant = occupied[next];
        if (occupant == null) {
          // Empty railway cell — can pass through and continue.
          moves.add(next);
          queue.add(next);
        } else if (occupant.camp != piece.camp &&
            !BoardConstants.isCamp(next) &&
            _canAttack(piece, occupant, allPieces)) {
          // Enemy piece not in camp — can attack but stop here.
          moves.add(next);
        }
        // Own piece or protected camp — blocked, don't continue.
      }
    }
  }

  /// Returns true if movement from [from] to [to] crosses the river
  /// on a column that has no connection (only cols 0, 2, 4 are connected).
  static bool _isCrossRiver(Position from, Position to) {
    final crossingDown = from.row == 5 && to.row == 6;
    final crossingUp = from.row == 6 && to.row == 5;
    if (!crossingDown && !crossingUp) return false;
    return to.col != 0 && to.col != 2 && to.col != 4;
  }

  // ── Camp-to-camp jumping (diagonal connections between camps) ──────

  /// If [piece] is in a camp, it can jump to connected camps via
  /// diagonal camp-to-camp links, as long as intermediate camps are empty.
  static void _addCampJumpMoves(
    Piece piece,
    Map<Position, Piece> occupied,
    Set<Position> moves,
  ) {
    if (!BoardConstants.isCamp(piece.position)) return;

    final visited = <Position>{piece.position};
    final queue = Queue<Position>();
    queue.add(piece.position);

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();

      for (final neighbor in BoardConstants.diagonalCampNeighbors(current)) {
        if (visited.contains(neighbor)) continue;
        visited.add(neighbor);

        final occupant = occupied[neighbor];
        if (occupant == null) {
          // Empty camp — can land here AND continue through.
          moves.add(neighbor);
          queue.add(neighbor);
        }
        // Occupied camp — cannot pass through or attack in camp.
      }
    }
  }
}
