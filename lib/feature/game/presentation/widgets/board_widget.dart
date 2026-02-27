import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/board_constants.dart';
import '../../../../core/widgets/scale_button.dart';
import '../../domain/entities/piece.dart';
import '../../domain/entities/position.dart';
import '../controllers/game_controller.dart';
import 'battle_effect_widget.dart';
import 'board_painter.dart';
import 'piece_widget.dart';

/// Renders the entire 5×12 军棋 board.
///
/// The board is laid out using a [LayoutBuilder] so it always fits the
/// available space without scrolling.
class BoardWidget extends StatelessWidget {
  const BoardWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<GameController>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final cellW = constraints.maxWidth / BoardConstants.cols;
        final cellH = constraints.maxHeight / BoardConstants.rows;
        // Limit board height to 85% of available space to avoid over-stretching.
        final maxCellH = (constraints.maxHeight * 0.85) / BoardConstants.rows;
        final candidateH = cellH < maxCellH ? cellH : maxCellH;
        final cellSize = cellW < candidateH ? cellW : candidateH;

        return Center(
          child: SizedBox(
            width: cellSize * BoardConstants.cols,
            height: cellSize * BoardConstants.rows,
            child: Stack(
              children: [
                // ── Board background (painter) ────────────────────────
                Obx(
                  () => CustomPaint(
                    painter: BoardPainter(
                      cellSize: cellSize,
                      selectedPosition:
                          controller.selectedPiece.value?.position,
                      aiHighlightPosition: controller.aiHighlightPosition.value,
                      validMovePositions: controller.validMoves.toList(),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),

                // ── Invisible tap layer (one ScaleButton per cell) ────
                _TapLayer(controller: controller, cellSize: cellSize),

                // ── Pieces layer (AnimatedPositioned for smooth moves) ─
                // IgnorePointer lets taps pass through to _TapLayer below.
                IgnorePointer(
                  child: Obx(
                    () => Stack(
                      children: [
                        ..._buildPieces(controller.pieces, cellSize),
                        // ── Battle clash effect ─────────────────────────
                        if (controller.battleEffectPosition.value != null)
                          BattleEffectWidget(
                            key: ValueKey(controller.battleEffectKey.value),
                            position: controller.battleEffectPosition.value!,
                            cellSize: cellSize,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildPieces(
    List<Piece> pieces,
    double cellSize,
  ) {
    final pieceW = PieceWidget.pieceWidth(cellSize);
    final pieceH = PieceWidget.pieceHeight(cellSize);
    final padX = (cellSize - pieceW) / 2;
    final padY = (cellSize - pieceH) / 2;
    return [
      for (final p in pieces)
        if (p.isAlive)
          AnimatedPositioned(
            key: ValueKey(p.id),
            left: p.position.col * cellSize + padX,
            top: p.position.row * cellSize + padY,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            child: PieceWidget(
              piece: p,
              cellSize: cellSize,
              isVisible: p.isRevealed,
            ),
          ),
    ];
  }
}

/// A grid of transparent tap zones, one per valid board cell.
class _TapLayer extends StatelessWidget {
  const _TapLayer({required this.controller, required this.cellSize});

  final GameController controller;
  final double cellSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int row = 0; row < BoardConstants.rows; row++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int col = 0; col < BoardConstants.cols; col++)
                _TapCell(
                  pos: Position(row, col),
                  controller: controller,
                  size: cellSize,
                ),
            ],
          ),
      ],
    );
  }
}

class _TapCell extends StatelessWidget {
  const _TapCell({
    required this.pos,
    required this.controller,
    required this.size,
  });

  final Position pos;
  final GameController controller;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ScaleButton(
      onTap: () => controller.onCellTapped(pos),
      child: SizedBox(width: size, height: size),
    );
  }
}
