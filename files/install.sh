#!/bin/bash
# install.sh — Flutter 工作流一键安装

set -e

CLAUDE_DIR="$HOME/.claude"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🐦 安装 Flutter 工作流"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 创建目录
mkdir -p "$CLAUDE_DIR/commands"
mkdir -p "$CLAUDE_DIR/agents"
mkdir -p "$CLAUDE_DIR/rules"
mkdir -p "$CLAUDE_DIR/skills/flutter-verification-loop"
mkdir -p "$CLAUDE_DIR/skills/flutter-architecture"
mkdir -p "$(pwd)/.claude"

# 安装命令
echo "📋 安装命令..."
cp "$SCRIPT_DIR/commands/flutter-feature.md" "$CLAUDE_DIR/commands/"
echo "   ✓ /flutter-feature"

# 安装代理
echo "🤖 安装代理..."
cp "$SCRIPT_DIR/agents/flutter-reviewer.md" "$CLAUDE_DIR/agents/"
echo "   ✓ flutter-reviewer"

# 安装规则
echo "📏 安装规则..."
cp "$SCRIPT_DIR/rules/flutter-coding-style.md" "$CLAUDE_DIR/rules/"
cp "$SCRIPT_DIR/rules/flutter-testing.md" "$CLAUDE_DIR/rules/"
echo "   ✓ flutter-coding-style"
echo "   ✓ flutter-testing"

# 安装技能
echo "🧠 安装技能..."
cp "$SCRIPT_DIR/skills/flutter-verification-loop/SKILL.md" \
   "$CLAUDE_DIR/skills/flutter-verification-loop/"
cp "$SCRIPT_DIR/skills/flutter-architecture/SKILL.md" \
   "$CLAUDE_DIR/skills/flutter-architecture/"
echo "   ✓ flutter-verification-loop"
echo "   ✓ flutter-architecture"

# 安装项目配置
echo "⚙️  安装项目配置..."
if [ ! -f "$(pwd)/.claude/flutter-verify-config.json" ]; then
  cp "$SCRIPT_DIR/.claude/flutter-verify-config.json" "$(pwd)/.claude/"
  echo "   ✓ .claude/flutter-verify-config.json（请根据项目修改）"
else
  echo "   ⏭ .claude/flutter-verify-config.json 已存在，跳过"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ 安装完成！"
echo ""
echo "使用方式："
echo "  /flutter-feature \"实现用户登录页面\""
echo "  /flutter-feature \"添加购物车功能\" --auto"
echo "  /flutter-feature \"修复滚动卡顿\" --state=bloc"
echo ""
echo "⚠️  记得根据你的项目修改："
echo "  .claude/flutter-verify-config.json"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
