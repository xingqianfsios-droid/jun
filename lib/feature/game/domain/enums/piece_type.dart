/// All piece types in standard military chess (军棋).
enum PieceType {
  commander, // 司令 rank 10
  marshal, // 军长 rank 9
  divisionCommander, // 师长 rank 8
  brigadeCommander, // 旅长 rank 7
  regimentCommander, // 团长 rank 6
  battalionCommander, // 营长 rank 5
  companyCommander, // 连长 rank 4
  platoonCommander, // 排长 rank 3
  engineer, // 工兵 rank 2
  mine, // 地雷 – cannot move
  bomb, // 炸弹 – mutual destruction
  flag, // 军旗 – cannot move; capturing it wins the game
}

extension PieceTypeExtension on PieceType {
  String get displayName {
    switch (this) {
      case PieceType.commander:
        return '司令';
      case PieceType.marshal:
        return '军长';
      case PieceType.divisionCommander:
        return '师长';
      case PieceType.brigadeCommander:
        return '旅长';
      case PieceType.regimentCommander:
        return '团长';
      case PieceType.battalionCommander:
        return '营长';
      case PieceType.companyCommander:
        return '连长';
      case PieceType.platoonCommander:
        return '排长';
      case PieceType.engineer:
        return '工兵';
      case PieceType.mine:
        return '地雷';
      case PieceType.bomb:
        return '炸弹';
      case PieceType.flag:
        return '军旗';
    }
  }

  int? get rank {
    switch (this) {
      case PieceType.commander:
        return 10;
      case PieceType.marshal:
        return 9;
      case PieceType.divisionCommander:
        return 8;
      case PieceType.brigadeCommander:
        return 7;
      case PieceType.regimentCommander:
        return 6;
      case PieceType.battalionCommander:
        return 5;
      case PieceType.companyCommander:
        return 4;
      case PieceType.platoonCommander:
        return 3;
      case PieceType.engineer:
        return 2;
      case PieceType.mine:
        return null;
      case PieceType.bomb:
        return null;
      case PieceType.flag:
        return null;
    }
  }

  /// Whether this piece type is allowed to move.
  bool get canMove => this != PieceType.mine && this != PieceType.flag;

  /// Number of this piece type per side.
  int get count {
    switch (this) {
      case PieceType.commander:
        return 1;
      case PieceType.marshal:
        return 1;
      case PieceType.divisionCommander:
        return 2;
      case PieceType.brigadeCommander:
        return 2;
      case PieceType.regimentCommander:
        return 2;
      case PieceType.battalionCommander:
        return 2;
      case PieceType.companyCommander:
        return 3;
      case PieceType.platoonCommander:
        return 3;
      case PieceType.engineer:
        return 3;
      case PieceType.mine:
        return 3;
      case PieceType.bomb:
        return 2;
      case PieceType.flag:
        return 1;
    }
  }
}




