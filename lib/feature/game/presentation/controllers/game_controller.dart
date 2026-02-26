import 'package:get/get.dart';

import '../../domain/entities/piece.dart';
import '../../domain/entities/position.dart';
import '../../domain/enums/camp.dart';
import '../../domain/enums/piece_type.dart';
import '../../engine/battle_engine.dart';
import '../../engine/board_initializer.dart';
import '../../engine/move_validator.dart';

/// Phases of a game session.
enum GamePhase { playing, passTurn, battleAnimation, ended }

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

    if (selected == null) {
      _trySelect(tapped);
      return;
    }

    if (validMoves.contains(pos)) {
      if (tapped == null) {
        _executeMove(selected, pos);
      } else if (tapped.camp != selected.camp) {
        _executeAttack(selected, tapped);
      }
      return;
    }

    // Tap on another own piece → switch selection.
    if (tapped != null && tapped.camp == currentTurn.value) {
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

  void _trySelect(Piece? piece) {
    if (piece == null ||
        piece.camp != currentTurn.value ||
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
    piece.position = target;
    pieces.refresh();
    _clearSelection();
    _nextTurn();
  }

  void _executeAttack(Piece attacker, Piece defender) {
    // Reveal both pieces permanently.
    attacker.isRevealed = true;
    defender.isRevealed = true;

    final outcome = BattleEngine.resolve(attacker, defender);
    final targetPos = defender.position;

    switch (outcome) {
      case BattleOutcome.attackerWins:
        defender.isAlive = false;
        attacker.position = targetPos;
      case BattleOutcome.defenderWins:
        attacker.isAlive = false;
      case BattleOutcome.bothDie:
        attacker.isAlive = false;
        defender.isAlive = false;
    }

    lastBattleAttacker.value = attacker;
    lastBattleDefender.value = defender;
    lastBattleResult.value = BattleEngine.describe(outcome, attacker, defender);

    pieces.refresh();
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

