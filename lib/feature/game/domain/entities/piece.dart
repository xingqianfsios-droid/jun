import '../enums/camp.dart';
import '../enums/piece_type.dart';
import 'position.dart';

/// A single chess piece on the board.
class Piece {
  Piece({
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

  /// Mutable game state – updated by the engine during play.
  Position position;
  bool isRevealed;
  bool isAlive;
}



