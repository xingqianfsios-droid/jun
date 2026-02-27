import 'package:get/get.dart';

import '../../domain/entities/piece.dart';
import '../../domain/entities/position.dart';
import '../../domain/enums/camp.dart';
import '../../domain/enums/piece_type.dart';
import '../../engine/battle_engine.dart';
import '../../engine/board_initializer.dart';
import '../../engine/move_validator.dart';

/// Phases of a game session.
enum GamePhase { playing, flipAnimation, passTurn, battleAnimation, ended }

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

    // Reveal both and apply battle result.
    final revealedAttacker = attacker.copyWith(isRevealed: true);
    final revealedDefender = defender.copyWith(isRevealed: true);

    late final Piece finalAttacker;
    late final Piece finalDefender;

    switch (outcome) {
      case BattleOutcome.attackerWins:
        finalAttacker =
            revealedAttacker.copyWith(position: targetPos);
        finalDefender = revealedDefender.copyWith(isAlive: false);
      case BattleOutcome.defenderWins:
        finalAttacker = revealedAttacker.copyWith(isAlive: false);
        finalDefender = revealedDefender;
      case BattleOutcome.bothDie:
        finalAttacker = revealedAttacker.copyWith(isAlive: false);
        finalDefender = revealedDefender.copyWith(isAlive: false);
    }

    _updatePiece(attacker, finalAttacker);
    _updatePiece(defender, finalDefender);

    lastBattleAttacker.value = finalAttacker;
    lastBattleDefender.value = finalDefender;
    lastBattleResult.value =
        BattleEngine.describe(outcome, finalAttacker, finalDefender);

    _clearSelection();
    _checkFlagWin();

    if (phase.value == GamePhase.ended) return;

    phase.value = GamePhase.battleAnimation;
    Future.delayed(const Duration(seconds: 2), () {
      if (phase.value != GamePhase.battleAnimation) return;
      _nextTurn();
    });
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
    final hasUnrevealed =
        pieces.any((p) => p.isAlive && !p.isRevealed);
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
  int aliveCountByType(Camp camp, PieceType type) => pieces
      .where((p) => p.camp == camp && p.type == type && p.isAlive)
      .length;
}
