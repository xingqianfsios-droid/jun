import 'package:get/get.dart';

import '../../domain/entities/piece.dart';
import '../../domain/entities/position.dart';
import '../../domain/enums/camp.dart';
import '../../domain/enums/piece_type.dart';
import '../../engine/battle_engine.dart';
import '../../engine/board_initializer.dart';
import '../../engine/move_validator.dart';

/// Phases of a game session.
enum GamePhase {
  playing,
  flipAnimation,
  passTurn,
  battleReveal, // Board-level battle animation (reveal → charge → impact)
  battleAnimation, // Result overlay displayed
  ended,
}

/// Central GetX controller that manages all game state.
class GameController extends GetxController {
  // ── Reactive state ─────────────────────────────────────────────────────
  final pieces = <Piece>[].obs;
  final currentTurn = Camp.red.obs;
  final selectedPiece = Rxn<Piece>();
  final validMoves = <Position>[].obs;
  final phase = GamePhase.playing.obs;
  final winner = Rxn<Camp>();

  // Battle animation data
  final lastBattleAttacker = Rxn<Piece>();
  final lastBattleDefender = Rxn<Piece>();
  final lastBattleResult = RxnString();
  final battleEffectPosition = Rxn<Position>(); // Clash effect location
  final battleEffectKey = 0.obs; // Monotonic counter to force effect replay

  // ── Public API ─────────────────────────────────────────────────────────

  /// Resets the board and starts a new game.
  void initGame() {
    pieces.value = BoardInitializer.createInitialPieces();
    currentTurn.value = Camp.red;
    selectedPiece.value = null;
    validMoves.value = [];
    phase.value = GamePhase.playing;
    winner.value = null;
    lastBattleAttacker.value = null;
    lastBattleDefender.value = null;
    lastBattleResult.value = null;
    battleEffectPosition.value = null;
    battleEffectKey.value = 0;
  }

  /// Called when the user taps a board cell at [pos].
  void onCellTapped(Position pos) {
    if (phase.value != GamePhase.playing) return;

    final tapped = _pieceAt(pos);
    final selected = selectedPiece.value;

    // ── Flip: tap any unrevealed piece → flip it (costs a turn) ─────
    // Both camps' pieces can be flipped by either player (暗棋 variant rule).
    if (tapped != null && !tapped.isRevealed) {
      _executeFlip(tapped);
      return;
    }

    // ── No piece selected yet ───────────────────────────────────────
    if (selected == null) {
      _trySelect(tapped);
      return;
    }

    // ── A piece is selected; tap a valid move target ────────────────
    if (validMoves.contains(pos)) {
      if (tapped == null) {
        _executeMove(selected, pos);
      } else if (tapped.camp != selected.camp) {
        _executeAttack(selected, tapped);
      }
      return;
    }

    // Tap on another own revealed piece → switch selection.
    if (tapped != null &&
        tapped.camp == currentTurn.value &&
        tapped.isRevealed) {
      _trySelect(tapped);
    } else {
      _clearSelection();
    }
  }

  /// Called after the "Pass to X" interstitial is confirmed.
  void confirmPassTurn() {
    if (phase.value == GamePhase.passTurn) {
      phase.value = GamePhase.playing;
    }
  }

  // ── Private helpers ────────────────────────────────────────────────────

  /// Replaces a piece in the list with an updated copy.
  void _updatePiece(Piece old, Piece updated) {
    final index = pieces.indexOf(old);
    if (index >= 0) {
      pieces[index] = updated;
    }
  }

  void _executeFlip(Piece piece) {
    _updatePiece(piece, piece.copyWith(isRevealed: true));
    _clearSelection();

    // Brief delay for flip animation before switching turns.
    phase.value = GamePhase.flipAnimation;
    Future.delayed(const Duration(milliseconds: 600), () {
      if (phase.value != GamePhase.flipAnimation) return;
      _nextTurn();
    });
  }

  void _trySelect(Piece? piece) {
    if (piece == null ||
        piece.camp != currentTurn.value ||
        !piece.isRevealed ||
        !piece.type.canMove) {
      _clearSelection();
      return;
    }
    selectedPiece.value = piece;
    validMoves.value = MoveValidator.getValidMoves(piece, pieces);
  }

  void _clearSelection() {
    selectedPiece.value = null;
    validMoves.value = [];
  }

  void _executeMove(Piece piece, Position target) {
    _updatePiece(piece, piece.copyWith(position: target));
    _clearSelection();
    _nextTurn();
  }

  void _executeAttack(Piece attacker, Piece defender) {
    final outcome = BattleEngine.resolve(attacker, defender);
    final targetPos = defender.position;
    final attackerId = attacker.id;
    final defenderId = defender.id;

    // Pre-compute overlay display data.
    final revealedAttacker = attacker.copyWith(isRevealed: true);
    final revealedDefender = defender.copyWith(isRevealed: true);
    lastBattleAttacker.value = revealedAttacker;
    lastBattleDefender.value = revealedDefender;
    lastBattleResult.value =
        BattleEngine.describe(outcome, revealedAttacker, revealedDefender);

    _clearSelection();
    battleEffectPosition.value = null;
    phase.value = GamePhase.battleReveal;

    // ── Phase 1 (0ms): Reveal both pieces → flip animation plays ────
    _updatePieceById(attackerId, (p) => p.copyWith(isRevealed: true));
    _updatePieceById(defenderId, (p) => p.copyWith(isRevealed: true));

    // ── Phase 2 (650ms): Attacker charges toward defender ───────────
    Future.delayed(const Duration(milliseconds: 650), () {
      if (phase.value != GamePhase.battleReveal) return;
      _updatePieceById(attackerId, (p) => p.copyWith(position: targetPos));
    });

    // ── Phase 3 (950ms): Impact effect + apply battle outcome ───────
    Future.delayed(const Duration(milliseconds: 950), () {
      if (phase.value != GamePhase.battleReveal) return;
      battleEffectPosition.value = targetPos;
      battleEffectKey.value++;

      switch (outcome) {
        case BattleOutcome.attackerWins:
          _updatePieceById(
            defenderId,
            (p) => p.copyWith(isAlive: false),
          );
        case BattleOutcome.defenderWins:
          _updatePieceById(
            attackerId,
            (p) => p.copyWith(isAlive: false),
          );
        case BattleOutcome.bothDie:
          _updatePieceById(
            attackerId,
            (p) => p.copyWith(isAlive: false),
          );
          _updatePieceById(
            defenderId,
            (p) => p.copyWith(isAlive: false),
          );
      }

      _checkFlagWin();
      if (phase.value == GamePhase.ended) return;

      // Switch to overlay phase.
      phase.value = GamePhase.battleAnimation;
    });

    // ── Phase 4 (2800ms): Dismiss overlay, next turn ────────────────
    Future.delayed(const Duration(milliseconds: 2800), () {
      if (phase.value == GamePhase.ended) return;
      if (phase.value != GamePhase.battleAnimation) return;
      battleEffectPosition.value = null;
      _nextTurn();
    });
  }

  /// Finds a piece by [id] and applies [transform] to produce the new copy.
  void _updatePieceById(String id, Piece Function(Piece) transform) {
    final index = pieces.indexWhere((p) => p.id == id);
    if (index >= 0) {
      pieces[index] = transform(pieces[index]);
    }
  }

  void _nextTurn() {
    currentTurn.value = currentTurn.value.opponent;
    _checkNoMoveWin();
    if (phase.value != GamePhase.ended) {
      phase.value = GamePhase.passTurn;
    }
  }

  // ── Win conditions ─────────────────────────────────────────────────────

  void _checkFlagWin() {
    final blueFlagAlive = pieces.any(
      (p) => p.camp == Camp.blue && p.type == PieceType.flag && p.isAlive,
    );
    if (!blueFlagAlive) {
      _endGame(Camp.red);
      return;
    }
    final redFlagAlive = pieces.any(
      (p) => p.camp == Camp.red && p.type == PieceType.flag && p.isAlive,
    );
    if (!redFlagAlive) _endGame(Camp.blue);
  }

  void _checkNoMoveWin() {
    final camp = currentTurn.value;

    // If this camp still has unrevealed pieces, they can flip one.
    final hasUnrevealed = pieces.any((p) => p.isAlive && !p.isRevealed);
    if (hasUnrevealed) return;

    // All pieces revealed: check if this camp has any movable piece.
    final hasMove = pieces
        .where((p) => p.camp == camp && p.isAlive && p.type.canMove)
        .any((p) => MoveValidator.getValidMoves(p, pieces).isNotEmpty);
    if (!hasMove) _endGame(camp.opponent);
  }

  void _endGame(Camp victoryCamp) {
    winner.value = victoryCamp;
    phase.value = GamePhase.ended;
  }

  // ── Board query ────────────────────────────────────────────────────────

  Piece? _pieceAt(Position pos) {
    for (final p in pieces) {
      if (p.isAlive && p.position == pos) return p;
    }
    return null;
  }

  /// Returns alive piece counts for display.
  int aliveCount(Camp camp) =>
      pieces.where((p) => p.camp == camp && p.isAlive).length;

  /// Piece counts by type for a camp (for sidebar stats).
  int aliveCountByType(Camp camp, PieceType type) =>
      pieces.where((p) => p.camp == camp && p.type == type && p.isAlive).length;
}
