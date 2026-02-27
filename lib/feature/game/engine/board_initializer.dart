import '../../../core/constants/board_constants.dart';
import '../domain/entities/piece.dart';
import '../domain/enums/camp.dart';
import '../domain/enums/piece_type.dart';

/// Creates a randomly arranged initial board for a new game.
class BoardInitializer {
  BoardInitializer._();

  /// Returns all 50 pieces (25 per side) randomly distributed across the
  /// entire board. Camp cells (行营) are left empty at the start.
  /// Pieces from both sides are fully intermixed — no per-side zones.
  static List<Piece> createInitialPieces() {
    // Build all 50 piece descriptors (camp + type).
    final List<_PieceSpec> specs = [];
    for (final camp in Camp.values) {
      for (final type in PieceType.values) {
        for (int i = 0; i < type.count; i++) {
          specs.add(_PieceSpec(camp, type, i));
        }
      }
    }
    specs.shuffle();

    // 50 valid positions (excludes 10 camp cells).
    final positions = BoardConstants.allValidPositions..shuffle();

    // Pair each spec with a position.
    return [
      for (int i = 0; i < specs.length; i++)
        Piece(
          id: '${specs[i].camp.name}_${specs[i].type.name}_${specs[i].index}',
          camp: specs[i].camp,
          type: specs[i].type,
          position: positions[i],
        ),
    ];
  }
}

class _PieceSpec {
  const _PieceSpec(this.camp, this.type, this.index);
  final Camp camp;
  final PieceType type;
  final int index;
}

