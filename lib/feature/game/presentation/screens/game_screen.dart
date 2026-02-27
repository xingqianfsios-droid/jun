import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/widgets/scale_button.dart';
import '../../domain/enums/camp.dart';
import '../controllers/game_controller.dart';
import '../widgets/board_widget.dart';
import '../widgets/game_overlays.dart';

/// Main gameplay screen.
class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<GameController>();
    return Scaffold(
      backgroundColor: const Color(0xFF1A0A00),
      body: SafeArea(
        child: Obx(() => _buildBody(controller)),
      ),
    );
  }

  Widget _buildBody(GameController controller) {
    final phase = controller.phase.value;

    return Stack(
      children: [
        Column(
          children: [
            _TopBar(controller: controller),
            const Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: BoardWidget(),
              ),
            ),
            _BottomBar(controller: controller),
          ],
        ),

        // ── Overlays ──────────────────────────────────────────────────
        if (phase == GamePhase.passTurn)
          PassTurnOverlay(controller: controller),

        if (phase == GamePhase.battleAnimation)
          BattleResultOverlay(controller: controller),

        if (phase == GamePhase.ended)
          GameEndOverlay(controller: controller),
      ],
    );
  }
}

// ── Top bar ────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  const _TopBar({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: const Color(0xFF0D0500),
      child: Row(
        children: [
          ScaleButton(
            onTap: () => _confirmBack(context),
            child: const Icon(Icons.arrow_back_ios, color: Colors.white70, size: 20),
          ),
          const Spacer(),
          _TurnBadge(controller: controller),
          const Spacer(),
          ScaleButton(
            onTap: () => _confirmRestart(context, controller),
            child: const Icon(Icons.refresh, color: Colors.white70, size: 22),
          ),
        ],
      ),
    );
  }

  void _confirmBack(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF2A1500),
        title: const Text('退出游戏', style: TextStyle(color: Colors.white)),
        content: const Text('确定退出？进度将不被保存。',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Get.back();
            },
            child: const Text('确定', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _confirmRestart(BuildContext context, GameController c) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF2A1500),
        title: const Text('重新开始', style: TextStyle(color: Colors.white)),
        content: const Text('确定重置棋盘？',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              c.initGame();
            },
            child: const Text('确定', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _TurnBadge extends StatelessWidget {
  const _TurnBadge({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final camp = controller.currentTurn.value;
    final isRed = camp == Camp.red;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      decoration: BoxDecoration(
        color: isRed ? const Color(0xFFC62828) : const Color(0xFF1565C0),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isRed ? const Color(0xFFC62828) : const Color(0xFF1565C0))
                .withAlpha(120),
            blurRadius: 8,
          ),
        ],
      ),
      child: Text(
        '${camp.displayName} 回合',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
        ),
      ),
    );
  }
}

// ── Bottom bar ─────────────────────────────────────────────────────────────

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: const Color(0xFF0D0500),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _CampCounter(
            camp: Camp.red,
            count: controller.aliveCount(Camp.red),
          ),
          Container(
            width: 1,
            height: 24,
            color: Colors.white24,
          ),
          _CampCounter(
            camp: Camp.blue,
            count: controller.aliveCount(Camp.blue),
          ),
        ],
      ),
    );
  }
}

class _CampCounter extends StatelessWidget {
  const _CampCounter({required this.camp, required this.count});

  final Camp camp;
  final int count;

  @override
  Widget build(BuildContext context) {
    final isRed = camp == Camp.red;
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: isRed ? const Color(0xFFC62828) : const Color(0xFF1565C0),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '${camp.displayName} $count 子',
          style: const TextStyle(color: Colors.white60, fontSize: 13),
        ),
      ],
    );
  }
}




