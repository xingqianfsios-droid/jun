/// Represents the two factions in the military chess game.
enum Camp {
  red,
  blue;

  String get displayName => this == Camp.red ? '红方' : '蓝方';

  Camp get opponent => this == Camp.red ? Camp.blue : Camp.red;
}




