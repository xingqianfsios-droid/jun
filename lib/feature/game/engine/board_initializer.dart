import '../../../core/constants/board_constants.dart';
import '../domain/entities/piece.dart';
import '../domain/entities/position.dart';
import '../domain/enums/camp.dart';
import '../domain/enums/piece_type.dart';

/// Creates a randomly arranged initial board for a new game.
class BoardInitializer {
  BoardInitializer._();

  /// Returns all 50 pieces (25 per side) with random starting positions.
  /// The flag is always placed in one of the two headquarters cells.
  /// Camp cells (行营) are left empty at the start.
  static List<Piece> createInitialPieces() {
    return [
      ..._createSidePieces(Camp.blue),
      ..._createSidePieces(Camp.red),
    ];
  }

  static List<Piece> _createSidePieces(Camp camp) {
    final hqList = (camp == Camp.blue
            ? BoardConstants.blueHqCells.toList()
            : BoardConstants.redHqCells.toList())
      ..shuffle();

    // Valid positions already exclude camp cells.
    final allPositions = (camp == Camp.blue
            ? BoardConstants.blueValidPositions
            : BoardConstants.redValidPositions)
      ..shuffle();

    // Flag occupies a random HQ cell.
    final Position flagPos = hqList.first;

    // Remaining positions – remove the HQ taken by the flag.
    final List<Position> remaining =
        allPositions.where((p) => p != flagPos).toList();

    // Build the ordered type list (all types except flag).
    final List<PieceType> types = [];
    for (final type in PieceType.values) {
      if (type == PieceType.flag) continue;
      for (int i = 0; i < type.count; i++) {
        types.add(type);
      }
    }
    types.shuffle();

    final List<Piece> pieces = [];

    // Place the flag.
    pieces.add(
      Piece(
        id: '${camp.name}_flag',
        camp: camp,
        type: PieceType.flag,
        position: flagPos,
      ),
    );

    // Place the rest.
    for (int i = 0; i < types.length; i++) {
      pieces.add(
        Piece(
          id: '${camp.name}_${types[i].name}_$i',
          camp: camp,
          type: types[i],
          position: remaining[i],
        ),
      );
    }

    return pieces;
  }
}

