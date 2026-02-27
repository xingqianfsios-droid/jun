import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/widgets/scale_button.dart';
import '../../domain/enums/camp.dart';
import '../../engine/ai_player.dart';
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
                  ScaleButton(
                    onTap: () => controller.initGame(),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(30),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.refresh,
                          color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),

            // ── Board fills remaining space ──────────────────────────
            const Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(2, 8, 2, 20),
                child: BoardWidget(),
              ),
            ),
          ],
        ),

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
