import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/widgets/scale_button.dart';
import '../../domain/enums/camp.dart';
import '../../engine/ai_player.dart';
import '../../engine/game_sounds.dart';
import '../controllers/game_controller.dart';
import '../widgets/board_widget.dart';
import '../widgets/game_overlays.dart';

/// Main gameplay screen with sky-gradient background matching reference image.
class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<GameController>();
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF87CEEB), // Light sky blue
              Color(0xFFB0D4E8), // Pale blue
              Color(0xFFC8DFE8), // Very light blue-gray
            ],
          ),
        ),
        child: SafeArea(
          child: Obx(() => _buildBody(controller)),
        ),
      ),
    );
  }

  Widget _buildBody(GameController controller) {
    final phase = controller.phase.value;

    return Stack(
      children: [
        Column(
          children: [
            // ── Compact top controls ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  ScaleButton(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(30),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new,
                          color: Colors.white, size: 18),
                    ),
                  ),
                  const Spacer(),
                  _TurnBadge(controller: controller),
                  const Spacer(),
                  _DifficultyChip(controller: controller),
                  const SizedBox(width: 8),
                  _SoundToggle(),
                ],
              ),
            ),

            // ── Board fills remaining space ──────────────────────────
            const Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(0, 4, 0, 4),
                child: BoardWidget(),
              ),
            ),

            // ── Bottom toolbar ────────────────────────────────────────
            _BottomToolbar(controller: controller),
          ],
        ),

        // ── Stats panel overlay ──────────────────────────────────────
        if (controller.showStats.value) _StatsPanel(controller: controller),

        // ── Overlays ──────────────────────────────────────────────────
        if (phase == GamePhase.ended) GameEndOverlay(controller: controller),
      ],
    );
  }
}

// ── Turn badge ─────────────────────────────────────────────────────────────

class _TurnBadge extends StatelessWidget {
  const _TurnBadge({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final campAssigned = controller.humanCamp.value != null;
      final camp = controller.currentTurn.value;
      final isRed = camp == Camp.red;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color: campAssigned
              ? (isRed
                  ? const Color(0xFFC62828).withAlpha(200)
                  : const Color(0xFF1565C0).withAlpha(200))
              : Colors.black.withAlpha(120),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          campAssigned ? '${camp.displayName} 回合' : '请翻棋',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
      );
    });
  }
}

// ── Sound toggle ──────────────────────────────────────────────────────────

class _SoundToggle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final controller = Get.find<GameController>();
    return Obx(() {
      final on = controller.soundEnabled.value;
      return ScaleButton(
        onTap: () {
          controller.soundEnabled.value = !on;
          GameSounds.enabled = !on;
        },
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.black.withAlpha(30),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            on ? Icons.volume_up : Icons.volume_off,
            color: Colors.white,
            size: 18,
          ),
        ),
      );
    });
  }
}

// ── Bottom toolbar ─────────────────────────────────────────────────────────

class _BottomToolbar extends StatelessWidget {
  const _BottomToolbar({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final canUndo = controller.canUndo;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _ToolbarButton(
              icon: Icons.undo,
              label: '悔棋',
              enabled: canUndo,
              onTap: canUndo ? () => controller.undo() : null,
            ),
            _ToolbarButton(
              icon: Icons.refresh,
              label: '重新开始',
              enabled: true,
              onTap: () => controller.initGame(),
            ),
            _ToolbarButton(
              icon: Icons.bar_chart,
              label: '战况',
              enabled: true,
              onTap: () => controller.toggleStats(),
            ),
          ],
        ),
      );
    });
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.enabled,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = enabled ? Colors.white : Colors.white38;
    return ScaleButton(
      onTap: onTap ?? () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(enabled ? 50 : 20),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Difficulty selector chip ───────────────────────────────────────────────

class _DifficultyChip extends StatelessWidget {
  const _DifficultyChip({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final diff = controller.aiDifficulty.value;
      return ScaleButton(
        onTap: _cycleDifficulty,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _color(diff).withAlpha(180),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _label(diff),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    });
  }

  void _cycleDifficulty() {
    final values = AiDifficulty.values;
    final next = (controller.aiDifficulty.value.index + 1) % values.length;
    controller.aiDifficulty.value = values[next];
  }

  static String _label(AiDifficulty d) {
    switch (d) {
      case AiDifficulty.easy:
        return '低级';
      case AiDifficulty.medium:
        return '中级';
      case AiDifficulty.hard:
        return '高级';
    }
  }

  static Color _color(AiDifficulty d) {
    switch (d) {
      case AiDifficulty.easy:
        return const Color(0xFF4CAF50);
      case AiDifficulty.medium:
        return const Color(0xFFFF9800);
      case AiDifficulty.hard:
        return const Color(0xFFF44336);
    }
  }
}

// ── Stats panel ────────────────────────────────────────────────────────────

class _StatsPanel extends StatelessWidget {
  const _StatsPanel({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => controller.toggleStats(),
      child: Container(
        color: Colors.black.withAlpha(180),
        child: Center(
          child: GestureDetector(
            onTap: () {}, // Prevent dismissal when tapping the panel itself.
            child: Container(
              margin: const EdgeInsets.all(32),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1A0A00),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFD700), width: 2),
              ),
              child: Obx(() => _buildContent()),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    // Force Obx subscription to the RxList so alive counts update reactively.
    final _ = controller.pieces.length;
    final redAlive = controller.aliveCount(Camp.red);
    final blueAlive = controller.aliveCount(Camp.blue);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          '战况统计',
          style: TextStyle(
            color: Color(0xFFFFD700),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _CampStats(
              camp: Camp.red,
              alive: redAlive,
              captured: controller.redCaptured.value,
            ),
            Container(
              width: 1,
              height: 80,
              color: Colors.white24,
            ),
            _CampStats(
              camp: Camp.blue,
              alive: blueAlive,
              captured: controller.blueCaptured.value,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          '总步数: ${controller.totalMoves.value}',
          style: const TextStyle(color: Colors.white54, fontSize: 13),
        ),
        const SizedBox(height: 16),
        ScaleButton(
          onTap: () => controller.toggleStats(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(20),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              '关闭',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }
}

class _CampStats extends StatelessWidget {
  const _CampStats({
    required this.camp,
    required this.alive,
    required this.captured,
  });

  final Camp camp;
  final int alive;
  final int captured;

  @override
  Widget build(BuildContext context) {
    final isRed = camp == Camp.red;
    final color = isRed ? const Color(0xFFEF5350) : const Color(0xFF42A5F5);
    return Column(
      children: [
        Text(
          camp.displayName,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '存活: $alive',
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(
          '吃子: $captured',
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
      ],
    );
  }
}
