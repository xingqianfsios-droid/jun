import '../domain/entities/piece.dart';
import '../domain/enums/piece_type.dart';

/// Outcome of a battle between two pieces.
enum BattleOutcome { attackerWins, defenderWins, bothDie }

/// Resolves combat between two pieces according to standard 军棋 rules.
class BattleEngine {
  BattleEngine._();

  /// Returns the battle outcome when [attacker] challenges [defender].
  static BattleOutcome resolve(Piece attacker, Piece defender) {
    // Bomb always causes mutual annihilation – regardless of the other piece.
    if (attacker.type == PieceType.bomb ||
        defender.type == PieceType.bomb) {
      return BattleOutcome.bothDie;
    }

    // Flag can never fight – any attack on it wins.
    if (defender.type == PieceType.flag) {
      return BattleOutcome.attackerWins;
    }

    // Mine: only Engineer can defuse it; all other pieces are destroyed.
    if (defender.type == PieceType.mine) {
      return attacker.type == PieceType.engineer
          ? BattleOutcome.attackerWins
          : BattleOutcome.defenderWins;
    }

    // Normal ranked combat.
    final attackRank = attacker.type.rank!;
    final defendRank = defender.type.rank!;

    if (attackRank > defendRank) return BattleOutcome.attackerWins;
    if (attackRank < defendRank) return BattleOutcome.defenderWins;
    return BattleOutcome.bothDie;
  }

  /// Human-readable description of a battle result.
  static String describe(
    BattleOutcome outcome,
    Piece attacker,
    Piece defender,
  ) {
    switch (outcome) {
      case BattleOutcome.attackerWins:
        return '${attacker.camp.displayName}${attacker.type.displayName}'
            ' 击败 ${defender.camp.displayName}${defender.type.displayName}';
      case BattleOutcome.defenderWins:
        return '${defender.camp.displayName}${defender.type.displayName}'
            ' 击退 ${attacker.camp.displayName}${attacker.type.displayName}';
      case BattleOutcome.bothDie:
        return '⚡ 双方同归于尽！';
    }
  }
}




