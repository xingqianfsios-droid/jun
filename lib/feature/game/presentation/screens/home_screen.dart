import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/widgets/scale_button.dart';
import '../controllers/game_controller.dart';

/// Entry screen: title, start game, rules.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A0A00),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const _TitleSection(),
              const SizedBox(height: 64),
              ScaleButton(
                onTap: _startGame,
                child: _PrimaryButton(label: '⚔️  开始对战'),
              ),
              const SizedBox(height: 20),
              ScaleButton(
                onTap: _showRules,
                child: _OutlineButton(label: '📋  游戏规则'),
              ),
              const SizedBox(height: 48),
              const _VersionText(),
            ],
          ),
        ),
      ),
    );
  }

  void _startGame() {
    Get.find<GameController>().initGame();
    Get.toNamed('/game');
  }

  void _showRules() {
    Get.dialog(
      const AlertDialog(
        backgroundColor: Color(0xFF2A1500),
        title: Text('游戏规则', style: TextStyle(color: Color(0xFFFFD700))),
        content: _RulesContent(),
      ),
    );
  }
}

// ── Sub-widgets ────────────────────────────────────────────────────────────

class _TitleSection extends StatelessWidget {
  const _TitleSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text('🪖', style: TextStyle(fontSize: 72)),
        const SizedBox(height: 16),
        const Text(
          '军旗暗战',
          style: TextStyle(
            color: Color(0xFFFFD700),
            fontSize: 42,
            fontWeight: FontWeight.w900,
            letterSpacing: 10,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Dark Flag Battle',
          style: TextStyle(
            color: Colors.white.withAlpha(130),
            fontSize: 15,
            letterSpacing: 5,
          ),
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFC62828),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(2, 4)),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 3,
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 14),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFFFD700),
          fontSize: 17,
          fontWeight: FontWeight.bold,
          letterSpacing: 3,
        ),
      ),
    );
  }
}

class _VersionText extends StatelessWidget {
  const _VersionText();

  @override
  Widget build(BuildContext context) {
    return Text(
      'v1.0  ·  双人暗旗对战',
      style: TextStyle(color: Colors.white.withAlpha(70), fontSize: 12),
    );
  }
}

class _RulesContent extends StatelessWidget {
  const _RulesContent();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: Colors.white70, fontSize: 13, height: 1.6);
    return const SingleChildScrollView(
      child: Text(
        '📌 基本规则\n'
        '• 红蓝双方轮流行棋\n'
        '• 初始所有棋子背面朝上（全暗棋）\n'
        '• 点击棋子可翻开，消耗一个回合\n'
        '• 战斗后双方亮牌，永久可见\n'
        '• 每回合结束后传递设备给对方\n\n'
        '🎖 棋子等级（高者胜）\n'
        '司令(10) 军长(9) 师长(8) 旅长(7)\n'
        '团长(6) 营长(5) 连长(4) 排长(3) 工兵(2)\n\n'
        '⚠️ 特殊棋子\n'
        '• 炸弹：发生战斗同归于尽\n'
        '• 地雷：不可移动，工兵可排雷\n'
        '• 军旗：不可移动，被占领即判负\n\n'
        '🏕 特殊地形\n'
        '• 行营（绿圈）：其中棋子不可被攻击\n'
        '• 铁路（黑白虚线）：可沿线滑行任意格\n'
        '• 工兵在铁路上可转弯移动\n'
        '• 大本营（方框）：军旗初始位置',
        style: style,
      ),
    );
  }
}




