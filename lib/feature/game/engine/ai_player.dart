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

  // ── Easy: Pure random ─────────────────────────────────────────────────

  static AiAction? _chooseEasy(Camp camp, List<Piece> allPieces) {
    final actions = <AiAction>[];

    final unrevealed =
        allPieces.where((p) => p.isAlive && !p.isRevealed).toList();
    for (final piece in unrevealed) {
      actions.add(AiFlip(piece: piece));
    }

    final movable = allPieces
        .where((p) =>
            p.camp == camp && p.isAlive && p.isRevealed && p.type.canMove)
        .toList();
    for (final piece in movable) {
      final moves = MoveValidator.getValidMoves(piece, allPieces);
      for (final target in moves) {
        actions.add(AiMove(piece: piece, target: target));
      }
    }

    if (actions.isEmpty) return null;
    return actions[_rng.nextInt(actions.length)];
  }

  // ── Medium: Weighted scoring ──────────────────────────────────────────

  static AiAction? _chooseMedium(Camp camp, List<Piece> allPieces) {
    final scored = <(AiAction, double)>[];
    final occupied = <Position, Piece>{
      for (final p in allPieces)
        if (p.isAlive) p.position: p,
    };

    // Flip actions
    final unrevealed =
        allPieces.where((p) => p.isAlive && !p.isRevealed).toList();
    for (final piece in unrevealed) {
      scored.add((AiFlip(piece: piece), 5.0));
    }

    // Move/attack actions
    final movable = allPieces
        .where((p) =>
            p.camp == camp && p.isAlive && p.isRevealed && p.type.canMove)
        .toList();

    for (final piece in movable) {
      final moves = MoveValidator.getValidMoves(piece, allPieces);
      for (final target in moves) {
        final defender = occupied[target];
        double score = 1.0;

        if (defender != null && defender.camp != camp) {
          // Attack: score based on battle outcome
          final outcome = BattleEngine.resolve(piece, defender);
          switch (outcome) {
            case BattleOutcome.attackerWins:
              score = 10.0 + _pieceValue(defender.type);
            case BattleOutcome.bothDie:
              score = _pieceValue(defender.type) - _pieceValue(piece.type) + 3;
            case BattleOutcome.defenderWins:
              score = 0.1; // Avoid losing
          }
        } else {
          // Movement: slight preference for central positions
          score = 1.0 + (2 - (target.col - 2).abs()) * 0.3;
          // Strong preference for entering camp (safe zone)
          if (BoardConstants.isCamp(target)) {
            score += 8.0;
          }
        }

        if (score > 0) {
          scored.add((AiMove(piece: piece, target: target), score));
        }
      }
    }

    return _weightedPick(scored);
  }

  // ── Hard: Strong heuristic evaluation ─────────────────────────────────

  static AiAction? _chooseHard(Camp camp, List<Piece> allPieces) {
    final scored = <(AiAction, double)>[];
    final occupied = <Position, Piece>{
      for (final p in allPieces)
        if (p.isAlive) p.position: p,
    };

    // Flip actions: prefer flipping when few of own pieces are revealed
    final unrevealed =
        allPieces.where((p) => p.isAlive && !p.isRevealed).toList();
    final ownRevealed = allPieces
        .where((p) => p.camp == camp && p.isAlive && p.isRevealed)
        .length;
    final ownFlipScore = ownRevealed < 5 ? 8.0 : 3.0;
    for (final piece in unrevealed) {
      // Score own unrevealed pieces higher (intelligence gathering)
      final score = piece.camp == camp ? ownFlipScore : ownFlipScore * 0.5;
      scored.add((AiFlip(piece: piece), score));
    }

    // Move/attack actions with deeper evaluation
    final movable = allPieces
        .where((p) =>
            p.camp == camp && p.isAlive && p.isRevealed && p.type.canMove)
        .toList();

    for (final piece in movable) {
      final moves = MoveValidator.getValidMoves(piece, allPieces);
      for (final target in moves) {
        final defender = occupied[target];
        double score = 1.0;

        if (defender != null && defender.camp != camp) {
          final outcome = BattleEngine.resolve(piece, defender);
          switch (outcome) {
            case BattleOutcome.attackerWins:
              score = 15.0 + _pieceValue(defender.type) * 2;
              // Bonus for capturing flag
              if (defender.type == PieceType.flag) score += 100;
            case BattleOutcome.bothDie:
              final diff = _pieceValue(defender.type) - _pieceValue(piece.type);
              score = diff > 0 ? diff * 2 + 5 : 0.5;
              // Use bomb to take out high-value targets
              if (piece.type == PieceType.bomb &&
                  _pieceValue(defender.type) >= 8) {
                score = 20.0;
              }
            case BattleOutcome.defenderWins:
              score = 0.05; // Almost never do this
          }
        } else {
          // Movement heuristic
          score = 1.0;
          // Advance toward enemy side
          final advanceBonus = camp == Camp.blue
              ? (target.row - piece.position.row) * 0.5
              : (piece.position.row - target.row) * 0.5;
          score += advanceBonus.clamp(0.0, 2.0);
          // Central column preference
          score += (2 - (target.col - 2).abs()) * 0.3;
          // Strong preference for entering camp (safe zone)
          if (BoardConstants.isCamp(target)) {
            score += 10.0;
            // Extra bonus for protecting high-value pieces in camp
            if (_pieceValue(piece.type) >= 7) score += 5.0;
          }
          // Avoid moving high-value pieces into danger
          if (_pieceValue(piece.type) >= 8) {
            if (_isThreatenedAt(target, camp, occupied)) {
              score *= 0.2;
            }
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
        return 4; // Engineers are valuable (mine clearance)
      case PieceType.mine:
        return 3;
      case PieceType.bomb:
        return 7; // Bombs are tactically valuable
      case PieceType.flag:
        return 100; // Must protect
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
