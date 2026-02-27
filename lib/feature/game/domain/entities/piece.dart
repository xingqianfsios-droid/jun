import '../enums/camp.dart';
import '../enums/piece_type.dart';
import 'position.dart';

/// A single chess piece on the board.
///
/// Fields are final; use [copyWith] to create modified copies.
/// This ensures widget trees see distinct old/new instances,
/// enabling proper animation detection in didUpdateWidget.
class Piece {
  const Piece({
    required this.id,
    required this.camp,
    required this.type,
    required this.position,
    this.isRevealed = false,
    this.isAlive = true,
  });

  final String id;
  final Camp camp;
  final PieceType type;
  final Position position;
  final bool isRevealed;
  final bool isAlive;

  Piece copyWith({
    Position? position,
    bool? isRevealed,
    bool? isAlive,
  }) {
    return Piece(
      id: id,
      camp: camp,
      type: type,
      position: position ?? this.position,
      isRevealed: isRevealed ?? this.isRevealed,
      isAlive: isAlive ?? this.isAlive,
    );
  }
}

