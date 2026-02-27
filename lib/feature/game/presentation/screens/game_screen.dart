import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/widgets/scale_button.dart';
import '../../domain/enums/camp.dart';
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
                padding: EdgeInsets.fromLTRB(8, 0, 8, 12),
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
    final camp = controller.currentTurn.value;
    final isRed = camp == Camp.red;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: isRed
            ? const Color(0xFFC62828).withAlpha(200)
            : const Color(0xFF1565C0).withAlpha(200),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        '${camp.displayName} 回合',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
        ),
      ),
    );
  }
}
