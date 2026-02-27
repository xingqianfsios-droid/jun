import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/widgets/scale_button.dart';
import '../../domain/entities/piece.dart';
import '../../domain/enums/camp.dart';
import '../../domain/enums/piece_type.dart';
import '../controllers/game_controller.dart';

// ── Pass-turn interstitial ─────────────────────────────────────────────────

/// Covers the board between turns so neither player can peek at the
/// opponent's pieces.
class PassTurnOverlay extends StatelessWidget {
  const PassTurnOverlay({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final next = controller.currentTurn.value;
    final isRed = next == Camp.red;
    final campColor = isRed ? const Color(0xFFC62828) : const Color(0xFF1565C0);

    return GestureDetector(
      onTap: controller.confirmPassTurn,
      child: Container(
        color: Colors.black.withAlpha(220),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: campColor,
                  shape: BoxShape.circle,
                  border:
                      Border.all(color: Colors.white.withAlpha(100), width: 2),
                ),
                child: const Icon(Icons.person, color: Colors.white, size: 52),
              ),
              const SizedBox(height: 28),
              Text(
                '请将设备传给${next.displayName}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${next.displayName} 的回合',
                style: TextStyle(
                  color: campColor.withAlpha(230),
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 56),
              Text(
                '点击任意处继续',
                style: TextStyle(
                  color: Colors.white.withAlpha(130),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Battle-result overlay ──────────────────────────────────────────────────

class BattleResultOverlay extends StatefulWidget {
  const BattleResultOverlay({super.key, required this.controller});

  final GameController controller;

  @override
  State<BattleResultOverlay> createState() => _BattleResultOverlayState();
}

class _BattleResultOverlayState extends State<BattleResultOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutBack),
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOut),
    );
    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final attacker = widget.controller.lastBattleAttacker.value;
    final defender = widget.controller.lastBattleDefender.value;
    if (attacker == null || defender == null) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _entranceController,
      builder: (context, child) {
        return Container(
          color: Colors.black.withAlpha((_fadeAnim.value * 160).round()),
          child: Center(
            child: Transform.scale(
              scale: _scaleAnim.value,
              child: Opacity(
                opacity: _fadeAnim.value,
                child: child,
              ),
            ),
          ),
        );
      },
      child: _buildCard(attacker, defender),
    );
  }

  Widget _buildCard(Piece attacker, Piece defender) {
    return Container(
      margin: const EdgeInsets.all(32),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A0A00),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD700), width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '⚔️  战斗结果',
            style: TextStyle(
              color: Color(0xFFFFD700),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _PieceCard(piece: attacker, role: '进攻'),
              const Text(
                'VS',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              _PieceCard(piece: defender, role: '防守'),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            widget.controller.lastBattleResult.value ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _PieceCard extends StatelessWidget {
  const _PieceCard({required this.piece, required this.role});

  final Piece piece;
  final String role;

  @override
  Widget build(BuildContext context) {
    final isRed = piece.camp == Camp.red;
    final isDead = !piece.isAlive;
    final campColor = isRed ? const Color(0xFFC62828) : const Color(0xFF1565C0);

    return Column(
      children: [
        Text(
          role,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
        const SizedBox(height: 6),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: campColor.withAlpha(isDead ? 80 : 220),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDead ? Colors.grey : const Color(0xFFFFD700),
              width: 2,
            ),
          ),
          child: Center(
            child: Text(
              piece.type.displayName,
              style: TextStyle(
                color: isDead ? Colors.grey : Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                decoration: isDead ? TextDecoration.lineThrough : null,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          piece.camp.displayName,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
      ],
    );
  }
}

// ── Game-end overlay ───────────────────────────────────────────────────────

class GameEndOverlay extends StatelessWidget {
  const GameEndOverlay({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final camp = controller.winner.value;
    if (camp == null) return const SizedBox.shrink();

    final isRed = camp == Camp.red;
    final campColor = isRed ? const Color(0xFFEF5350) : const Color(0xFF42A5F5);

    return Container(
      color: Colors.black.withAlpha(210),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🏆', style: TextStyle(fontSize: 80)),
            const SizedBox(height: 24),
            Text(
              '${camp.displayName} 获胜！',
              style: TextStyle(
                color: campColor,
                fontSize: 36,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 52),
            ScaleButton(
              onTap: () {
                controller.initGame();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 44,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFC62828),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '再来一局',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ScaleButton(
              onTap: () => Get.back(),
              child: const Text(
                '返回主页',
                style: TextStyle(color: Colors.white54, fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
