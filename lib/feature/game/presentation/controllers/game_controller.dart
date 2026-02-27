import 'dart:async';

import 'package:get/get.dart';

import '../../domain/entities/piece.dart';
import '../../domain/entities/position.dart';
import '../../domain/enums/camp.dart';
import '../../domain/enums/piece_type.dart';
import '../../engine/ai_player.dart';
import '../../engine/battle_engine.dart';
import '../../engine/board_initializer.dart';
import '../../engine/game_sounds.dart';
import '../../engine/move_validator.dart';

/// Phases of a game session.
enum GamePhase {
  playing,
  flipAnimation,
  passTurn,
  battleReveal, // Board-level battle animation (reveal → charge → impact)
  ended,
}

/// A snapshot of the board state for undo support.
class _BoardSnapshot {
  _BoardSnapshot({
    required this.pieces,
    required this.currentTurn,
    required this.humanCamp,
    required this.aiCamp,
  });

  final List<Piece> pieces;
  final Camp currentTurn;
  final Camp? humanCamp;
  final Camp? aiCamp;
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

  /// The camp controlled by the human (null until first flip).
  final humanCamp = Rxn<Camp>();

  /// The camp controlled by AI (null until first flip).
  final aiCamp = Rxn<Camp>();

  /// AI difficulty level.
  final aiDifficulty = AiDifficulty.medium.obs;

  Timer? _aiTimer;
  Timer? _aiTimerPhase2;

  // Battle animation data
  final lastBattleAttacker = Rxn<Piece>();
  final lastBattleDefender = Rxn<Piece>();
  final lastBattleResult = RxnString();
  final battleEffectPosition = Rxn<Position>(); // Clash effect location
  final battleEffectKey = 0.obs; // Monotonic counter to force effect replay

  /// Position highlighted during AI's turn (shows which piece AI is acting on).
  final aiHighlightPosition = Rxn<Position>();

  /// Monotonic generation counter – incremented on every `initGame()` call
  /// so that stale `Future.delayed` callbacks from a previous game are ignored.
  int _gameGeneration = 0;

  // ── Undo support ──────────────────────────────────────────────────────
  final _undoStack = <_BoardSnapshot>[];

  /// Reactive count of undo-stack frames so Obx widgets can subscribe.
  /// (A plain getter that short-circuits `&&` would leave Obx with 0 Rx
  /// subscriptions when the stack is empty, causing a GetX assertion error.)
  final undoStackSize = 0.obs;

  /// Whether undo is available.
  ///
  /// Both [undoStackSize] and [phase] are always evaluated before the `&&`
  /// result so Obx always subscribes to at least one Rx variable.
  bool get canUndo {
    final hasFrames = undoStackSize.value > 0;
    final isPlaying = phase.value == GamePhase.playing;
    return hasFrames && isPlaying;
  }

  // ── Battle statistics ─────────────────────────────────────────────────
  final redCaptured = 0.obs; // pieces red has captured
  final blueCaptured = 0.obs; // pieces blue has captured
  final totalMoves = 0.obs;

  /// Whether the stats panel is visible.
  final showStats = false.obs;

  /// Sound enabled toggle (reactive for UI).
  final soundEnabled = true.obs;

  @override
  void onClose() {
    _aiTimer?.cancel();
    _aiTimerPhase2?.cancel();
    GameSounds.dispose();
    super.onClose();
  }

  // ── Public API ─────────────────────────────────────────────────────────

  /// Resets the board and starts a new game.
  void initGame() {
    _aiTimer?.cancel();
    _aiTimerPhase2?.cancel();
    _gameGeneration++;
    pieces.value = BoardInitializer.createInitialPieces();
    currentTurn.value = Camp.red;
    humanCamp.value = null;
    aiCamp.value = null;
    selectedPiece.value = null;
    validMoves.value = [];
    phase.value = GamePhase.playing;
    winner.value = null;
    lastBattleAttacker.value = null;
    lastBattleDefender.value = null;
    lastBattleResult.value = null;
    battleEffectPosition.value = null;
    battleEffectKey.value = 0;
    aiHighlightPosition.value = null;
    _undoStack.clear();
    undoStackSize.value = 0;
    redCaptured.value = 0;
    blueCaptured.value = 0;
    totalMoves.value = 0;
    showStats.value = false;
  }

  /// Called when the user taps a board cell at [pos].
  void onCellTapped(Position pos) {
    if (phase.value != GamePhase.playing) return;
    // Block human input during AI's turn.
    if (aiCamp.value != null && currentTurn.value == aiCamp.value) return;

    final tapped = _pieceAt(pos);
    final selected = selectedPiece.value;

    // ── Flip: tap any unrevealed piece → flip it (costs a turn) ─────
    // Both camps' pieces can be flipped by either player (暗棋 variant rule).
    if (tapped != null && !tapped.isRevealed) {
      // Only save snapshot if camp is already assigned (first flip cannot be undone).
      if (humanCamp.value != null) _saveSnapshot();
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
      _saveSnapshot();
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

  /// Undo the last human move (reverts to previous board state).
  void undo() {
    if (_undoStack.isEmpty) return;
    if (phase.value != GamePhase.playing) return;
    // Don't allow undo during AI turn
    if (aiCamp.value != null && currentTurn.value == aiCamp.value) return;

    _aiTimer?.cancel();
    _aiTimerPhase2?.cancel();
    final snapshot = _undoStack.removeLast();
    undoStackSize.value = _undoStack.length;
    pieces.value = snapshot.pieces;
    currentTurn.value = snapshot.currentTurn;
    humanCamp.value = snapshot.humanCamp;
    aiCamp.value = snapshot.aiCamp;
    _clearSelection();
    phase.value = GamePhase.playing;
  }

  /// Toggle stats panel visibility.
  void toggleStats() {
    showStats.value = !showStats.value;
  }

  /// Called after the "Pass to X" interstitial is confirmed.
  void confirmPassTurn() {
    if (phase.value == GamePhase.passTurn) {
      phase.value = GamePhase.playing;
    }
  }

  // ── Private helpers ────────────────────────────────────────────────────

  void _saveSnapshot() {
    _undoStack.add(_BoardSnapshot(
      pieces: pieces.map((p) => p.copyWith()).toList(),
      currentTurn: currentTurn.value,
      humanCamp: humanCamp.value,
      aiCamp: aiCamp.value,
    ));
    // Limit undo depth to 20 to avoid unbounded memory growth.
    if (_undoStack.length > 20) {
      _undoStack.removeAt(0);
    }
    undoStackSize.value = _undoStack.length;
  }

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
    totalMoves.value++;

    // First flip determines the human player's camp.
    if (humanCamp.value == null) {
      humanCamp.value = piece.camp;
      aiCamp.value = piece.camp.opponent;
    }

    GameSounds.playFlip();

    // Brief delay for flip animation before switching turns.
    phase.value = GamePhase.flipAnimation;
    final gen = _gameGeneration;
    Future.delayed(const Duration(milliseconds: 600), () {
      if (_gameGeneration != gen) return;
      if (phase.value != GamePhase.flipAnimation) return;
      _nextTurn();
    });
  }

  void _trySelect(Piece? piece) {
    // Before camp assignment, only flipping is allowed.
    if (humanCamp.value == null) {
      _clearSelection();
      return;
    }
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
    totalMoves.value++;
    GameSounds.playMove();
    _nextTurn();
  }

  void _executeAttack(Piece attacker, Piece defender) {
    final outcome = BattleEngine.resolve(attacker, defender);
    final targetPos = defender.position;
    final attackerId = attacker.id;
    final defenderId = defender.id;
    final gen = _gameGeneration;

    totalMoves.value++;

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
      if (_gameGeneration != gen) return;
      if (phase.value != GamePhase.battleReveal) return;
      _updatePieceById(attackerId, (p) => p.copyWith(position: targetPos));
    });

    // ── Phase 3 (950ms): Impact effect + apply battle outcome ───────
    Future.delayed(const Duration(milliseconds: 950), () {
      if (_gameGeneration != gen) return;
      if (phase.value != GamePhase.battleReveal) return;
      battleEffectPosition.value = targetPos;
      battleEffectKey.value++;

      GameSounds.playCapture();

      switch (outcome) {
        case BattleOutcome.attackerWins:
          _updatePieceById(
            defenderId,
            (p) => p.copyWith(isAlive: false),
          );
          _addCaptureCount(attacker.camp);
        case BattleOutcome.defenderWins:
          _updatePieceById(
            attackerId,
            (p) => p.copyWith(isAlive: false),
          );
          _addCaptureCount(defender.camp);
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

      // Brief delay for impact effect, then next turn.
      Future.delayed(const Duration(milliseconds: 500), () {
        if (_gameGeneration != gen) return;
        if (phase.value == GamePhase.ended) return;
        battleEffectPosition.value = null;
        _nextTurn();
      });
    });
  }

  void _addCaptureCount(Camp captor) {
    if (captor == Camp.red) {
      redCaptured.value++;
    } else {
      blueCaptured.value++;
    }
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
      phase.value = GamePhase.playing;
      _tryAiTurn();
    }
  }

  /// If the current turn belongs to the AI, schedule an automatic action.
  ///
  /// Two-phase execution: highlight the piece first (500ms), then execute.
  void _tryAiTurn() {
    if (aiCamp.value == null) return;
    if (currentTurn.value != aiCamp.value) return;
    if (phase.value != GamePhase.playing) return;

    _aiTimer?.cancel();
    final gen = _gameGeneration;

    _aiTimer = Timer(const Duration(milliseconds: 600), () {
      if (_gameGeneration != gen) return;
      if (phase.value != GamePhase.playing) return;
      if (currentTurn.value != aiCamp.value) return;

      final action = AiPlayer.chooseAction(
        aiCamp.value!,
        pieces.toList(),
        aiDifficulty.value,
      );
      if (action == null) {
        _endGame(aiCamp.value!.opponent);
        return;
      }

      // Phase 1: Show highlight on the piece the AI is about to act on.
      switch (action) {
        case AiFlip(:final piece):
          aiHighlightPosition.value = piece.position;
        case AiMove(:final piece, target: _):
          aiHighlightPosition.value = piece.position;
      }

      // Phase 2: Execute after a brief highlight delay.
      _aiTimerPhase2 = Timer(const Duration(milliseconds: 400), () {
        if (_gameGeneration != gen) return;
        if (phase.value != GamePhase.playing) return;

        aiHighlightPosition.value = null;

        switch (action) {
          case AiFlip(:final piece):
            final current = _pieceAt(piece.position);
            if (current != null && !current.isRevealed) {
              _executeFlip(current);
            }
          case AiMove(:final piece, :final target):
            final current = _pieceAt(piece.position);
            if (current == null) return;
            final targetPiece = _pieceAt(target);
            if (targetPiece == null) {
              _executeMove(current, target);
            } else if (targetPiece.camp != current.camp) {
              _executeAttack(current, targetPiece);
            }
        }
      });
    });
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
    GameSounds.playVictory();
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
