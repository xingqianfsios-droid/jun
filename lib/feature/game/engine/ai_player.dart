import 'dart:math';

import '../../../core/constants/board_constants.dart';
import '../domain/entities/piece.dart';
import '../domain/entities/position.dart';
import '../domain/enums/camp.dart';
import '../domain/enums/piece_type.dart';
import 'battle_engine.dart';
import 'move_validator.dart';

/// AI difficulty levels.
enum AiDifficulty { easy, medium, hard }

/// Represents a decision made by the AI.
sealed class AiAction {}

class AiFlip extends AiAction {
  AiFlip({required this.piece});
  final Piece piece;
}




class AiMove extends AiAction {
  AiMove({required this.piece, required this.target});
  final Piece piece;
  final Position target;
}

/// AI player with three difficulty levels.
class AiPlayer {
  AiPlayer._();

  static final _rng = Random();

  /// Returns a legal action for [camp] at the given [difficulty].
  static AiAction? chooseAction(
    Camp camp,
    List<Piece> allPieces,
    AiDifficulty difficulty,
  ) {
    switch (difficulty) {
      case AiDifficulty.easy:
        return _chooseEasy(camp, allPieces);
      case AiDifficulty.medium:
        return _chooseMedium(camp, allPieces);
      case AiDifficulty.hard:
        return _chooseHard(camp, allPieces);
    }
  }

  // ── Easy: Weighted random with basic attack awareness ───────────────

  static AiAction? _chooseEasy(Camp camp, List<Piece> allPieces) {
    final scored = <(AiAction, double)>[];
    final occupied = _buildOccupied(allPieces);

    // Flip actions — moderate preference
    final unrevealed =
        allPieces.where((p) => p.isAlive && !p.isRevealed).toList();
    for (final piece in unrevealed) {
      scored.add((AiFlip(piece: piece), 3.0));
    }

    // Move/attack actions
    final movable = _getMovable(camp, allPieces);
    for (final piece in movable) {
      final moves = MoveValidator.getValidMoves(piece, allPieces);
      for (final target in moves) {
        final defender = occupied[target];
        double score = 1.0;

        if (defender != null && defender.camp != camp) {
          final outcome = BattleEngine.resolve(piece, defender);
          switch (outcome) {
            case BattleOutcome.attackerWins:
              score = 6.0 + _pieceValue(defender.type);
            case BattleOutcome.bothDie:
              score = 1.5;
            case BattleOutcome.defenderWins:
              score = 0.3;
          }
        } else {
          // Camp entry bonus
          if (BoardConstants.isCamp(target)) score += 3.0;
        }

        if (score > 0) {
          scored.add((AiMove(piece: piece, target: target), score));
        }
      }
    }

    return _weightedPick(scored);
  }

  // ── Medium: Smart weighted scoring with tactical awareness ──────────

  static AiAction? _chooseMedium(Camp camp, List<Piece> allPieces) {
    final scored = <(AiAction, double)>[];
    final occupied = _buildOccupied(allPieces);

    // Flip actions
    final unrevealed =
        allPieces.where((p) => p.isAlive && !p.isRevealed).toList();
    final ownRevealed =
        allPieces.where((p) => p.camp == camp && p.isAlive && p.isRevealed);
    final flipScore = ownRevealed.length < 6 ? 6.0 : 2.0;
    for (final piece in unrevealed) {
      scored.add((AiFlip(piece: piece), flipScore));
    }

    // Move/attack actions
    final movable = _getMovable(camp, allPieces);
    for (final piece in movable) {
      final moves = MoveValidator.getValidMoves(piece, allPieces);
      for (final target in moves) {
        final defender = occupied[target];
        double score = 1.0;

        if (defender != null && defender.camp != camp) {
          final outcome = BattleEngine.resolve(piece, defender);
          switch (outcome) {
            case BattleOutcome.attackerWins:
              score = 12.0 + _pieceValue(defender.type);
              // Prioritize capturing flag
              if (defender.type == PieceType.flag) score += 100;
              // Prioritize clearing mines with engineers
              if (piece.type == PieceType.engineer &&
                  defender.type == PieceType.mine) {
                score += 15.0;
              }
            case BattleOutcome.bothDie:
              final diff = _pieceValue(defender.type) - _pieceValue(piece.type);
              score = diff > 0 ? diff * 2 + 5 : 0.5;
              // Bomb vs high-value target is good
              if (piece.type == PieceType.bomb &&
                  _pieceValue(defender.type) >= 7) {
                score = 15.0;
              }
            case BattleOutcome.defenderWins:
              score = 0.1;
          }
        } else {
          // Movement scoring
          score = 1.0 + (2 - (target.col - 2).abs()) * 0.3;
          // Camp entry bonus
          if (BoardConstants.isCamp(target)) {
            score += 8.0;
          }
          // Avoid moving into danger
          if (_pieceValue(piece.type) >= 7 &&
              _isThreatenedAt(target, camp, occupied)) {
            score *= 0.3;
          }
        }

        if (score > 0) {
          scored.add((AiMove(piece: piece, target: target), score));
        }
      }
    }

    return _weightedPick(scored);
  }

  // ── Hard: Strong heuristic evaluation ─────────────────────────────

  static AiAction? _chooseHard(Camp camp, List<Piece> allPieces) {
    final scored = <(AiAction, double)>[];
    final occupied = _buildOccupied(allPieces);

    // Flip actions: prefer flipping when few own pieces are revealed
    final unrevealed =
        allPieces.where((p) => p.isAlive && !p.isRevealed).toList();
    final ownRevealed = allPieces
        .where((p) => p.camp == camp && p.isAlive && p.isRevealed)
        .length;
    final ownFlipScore = ownRevealed < 5 ? 8.0 : 2.0;
    for (final piece in unrevealed) {
      final score = piece.camp == camp ? ownFlipScore : ownFlipScore * 0.4;
      scored.add((AiFlip(piece: piece), score));
    }

    // Move/attack actions with deep evaluation
    final movable = _getMovable(camp, allPieces);
    final enemyCamp = camp.opponent;

    // Pre-compute: does the enemy have engineers alive?
    final enemyHasEngineers = allPieces.any(
      (p) =>
          p.camp == enemyCamp &&
          p.type == PieceType.engineer &&
          p.isAlive &&
          p.isRevealed,
    );

    for (final piece in movable) {
      final moves = MoveValidator.getValidMoves(piece, allPieces);
      for (final target in moves) {
        final defender = occupied[target];
        double score = 1.0;

        if (defender != null && defender.camp != camp) {
          final outcome = BattleEngine.resolve(piece, defender);
          switch (outcome) {
            case BattleOutcome.attackerWins:
              score = 18.0 + _pieceValue(defender.type) * 2;
              // Capture flag = instant win
              if (defender.type == PieceType.flag) score += 200;
              // Engineer clearing mine → critical for winning
              if (piece.type == PieceType.engineer &&
                  defender.type == PieceType.mine) {
                score += 25.0;
              }
              // Kill enemy engineers to protect own mines
              if (defender.type == PieceType.engineer) {
                score += 10.0;
              }
            case BattleOutcome.bothDie:
              final diff = _pieceValue(defender.type) - _pieceValue(piece.type);
              score = diff > 0 ? diff * 2 + 5 : 0.3;
              // Bomb vs commander/marshal is excellent
              if (piece.type == PieceType.bomb &&
                  _pieceValue(defender.type) >= 8) {
                score = 25.0;
              }
              // Sacrifice low piece for high value is good
              if (_pieceValue(piece.type) <= 4 &&
                  _pieceValue(defender.type) >= 7) {
                score = 12.0;
              }
            case BattleOutcome.defenderWins:
              score = 0.02; // Almost never
          }
        } else {
          // Movement heuristics
          score = 1.0;

          // Advance toward enemy side
          final advanceBonus = camp == Camp.blue
              ? (target.row - piece.position.row) * 0.5
              : (piece.position.row - target.row) * 0.5;
          score += advanceBonus.clamp(0.0, 2.0);

          // Central column preference
          score += (2 - (target.col - 2).abs()) * 0.2;

          // Camp entry — strong preference, especially for high-value pieces
          if (BoardConstants.isCamp(target)) {
            score += 12.0;
            if (_pieceValue(piece.type) >= 7) score += 8.0;
          }

          // Move engineers toward enemy mines
          if (piece.type == PieceType.engineer) {
            final nearMine = _isAdjacentToEnemyMine(target, camp, occupied);
            if (nearMine) score += 10.0;
          }

          // Avoid moving high-value pieces into danger
          if (_pieceValue(piece.type) >= 7) {
            if (_isThreatenedAt(target, camp, occupied)) {
              score *= 0.15;
            }
          }

          // Protect flag: keep pieces near own flag if enemy has engineers
          if (enemyHasEngineers && _isNearOwnFlag(target, camp, allPieces)) {
            score += 3.0;
          }
        }

        if (score > 0) {
          scored.add((AiMove(piece: piece, target: target), score));
        }
      }
    }

    return _weightedPick(scored);
  }

  // ── Helpers ───────────────────────────────────────────────────────────

  static Map<Position, Piece> _buildOccupied(List<Piece> allPieces) => {
        for (final p in allPieces)
          if (p.isAlive) p.position: p,
      };

  static List<Piece> _getMovable(Camp camp, List<Piece> allPieces) => allPieces
      .where(
          (p) => p.camp == camp && p.isAlive && p.isRevealed && p.type.canMove)
      .toList();

  /// Piece value for scoring (higher = more valuable).
  static double _pieceValue(PieceType type) {
    switch (type) {
      case PieceType.commander:
        return 10;
      case PieceType.marshal:
        return 9;
      case PieceType.divisionCommander:
        return 8;
      case PieceType.brigadeCommander:
        return 7;
      case PieceType.regimentCommander:
        return 6;
      case PieceType.battalionCommander:
        return 5;
      case PieceType.companyCommander:
        return 4;
      case PieceType.platoonCommander:
        return 3;
      case PieceType.engineer:
        return 4;
      case PieceType.mine:
        return 3;
      case PieceType.bomb:
        return 7;
      case PieceType.flag:
        return 100;
    }
  }

  /// Checks if [pos] is adjacent to a revealed enemy piece that could attack.
  static bool _isThreatenedAt(
    Position pos,
    Camp ownCamp,
    Map<Position, Piece> occupied,
  ) {
    const directions = [
      Position(-1, 0),
      Position(1, 0),
      Position(0, -1),
      Position(0, 1),
    ];
    for (final dir in directions) {
      final neighbor = Position(pos.row + dir.row, pos.col + dir.col);
      final piece = occupied[neighbor];
      if (piece != null &&
          piece.camp != ownCamp &&
          piece.isRevealed &&
          piece.type.canMove) {
        return true;
      }
    }
    return false;
  }

  /// Checks if [pos] is adjacent to an enemy mine (for engineer targeting).
  static bool _isAdjacentToEnemyMine(
    Position pos,
    Camp ownCamp,
    Map<Position, Piece> occupied,
  ) {
    const directions = [
      Position(-1, 0),
      Position(1, 0),
      Position(0, -1),
      Position(0, 1),
    ];
    for (final dir in directions) {
      final neighbor = Position(pos.row + dir.row, pos.col + dir.col);
      final piece = occupied[neighbor];
      if (piece != null &&
          piece.camp != ownCamp &&
          piece.isRevealed &&
          piece.type == PieceType.mine) {
        return true;
      }
    }
    return false;
  }

  /// Checks if [pos] is near the own camp's flag (for defensive positioning).
  static bool _isNearOwnFlag(
    Position pos,
    Camp ownCamp,
    List<Piece> allPieces,
  ) {
    for (final p in allPieces) {
      if (p.camp == ownCamp && p.type == PieceType.flag && p.isAlive) {
        final dr = (pos.row - p.position.row).abs();
        final dc = (pos.col - p.position.col).abs();
        return dr + dc <= 2;
      }
    }
    return false;
  }

  /// Weighted random pick from scored actions.
  static AiAction? _weightedPick(List<(AiAction, double)> scored) {
    if (scored.isEmpty) return null;

    final totalWeight = scored.fold(0.0, (sum, e) => sum + e.$2);
    if (totalWeight <= 0) return scored[_rng.nextInt(scored.length)].$1;

    var roll = _rng.nextDouble() * totalWeight;
    for (final (action, weight) in scored) {
      roll -= weight;
      if (roll <= 0) return action;
    }
    return scored.last.$1;
  }
}
