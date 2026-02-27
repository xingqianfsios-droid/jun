# Flutter 工作流

**专为 Flutter 项目定制的 Claude Code 工作流**

一个命令完成：架构规划 → 依赖安装 → TDD 开发 → 多轮验证 → 代码审查 → Git 提交

---

## 文件结构

```
flutter-workflow/
├── commands/
│   └── flutter-feature.md          # /flutter-feature 主命令
├── agents/
│   └── flutter-reviewer.md         # Flutter 专项代码审查代理
├── rules/
│   ├── flutter-coding-style.md     # Widget、架构、命名规范
│   └── flutter-testing.md          # 三层测试策略规范
├── skills/
│   ├── flutter-verification-loop/  # Flutter 验证循环技能
│   │   └── SKILL.md
│   └── flutter-architecture/       # Clean Architecture 模式
│       └── SKILL.md
├── .claude/
│   └── flutter-verify-config.json  # 项目级验证配置
├── install.sh                      # 一键安装脚本
└── README.md
```

---

## 安装

```bash
bash install.sh
```

---

## 使用

```bash
# 基础用法（每步确认）
/flutter-feature "实现用户登录页面"

# 全自动执行
/flutter-feature "实现购物车功能" --auto

# 指定状态管理方案
/flutter-feature "实现消息列表" --state=bloc

# 指定构建平台
/flutter-feature "实现支付功能" --platform=android

# 不自动提交
/flutter-feature "修复滚动问题" --no-commit

# 跳过构建（只跑测试和 analyze）
/flutter-feature "添加工具函数" --skip-build
```

---

## 工作流步骤

```
STEP 1  📋 架构规划    Widget 树 + 状态管理 + 目录设计
STEP 2  📦 依赖安装    自动 flutter pub add + pub get
STEP 3  🧪 TDD 开发    Unit → Widget → Integration 三层测试
STEP 4  💾 检查点      保存当前开发状态
STEP 5  🔄 验证循环    analyze + format + test + build 反复验证
STEP 6  🔍 代码审查    Flutter 专项质量和安全审查
STEP 7  📦 Git 提交    规范化提交信息
        🧠 模式学习    提取本次 Flutter 开发模式
```

---

## 验证循环细节

每轮验证按顺序执行：

```bash
flutter analyze --fatal-infos        # 静态分析
dart format --set-exit-if-changed .  # 格式检查（失败自动修复）
flutter test --coverage              # 测试 + 覆盖率
flutter build apk --debug            # 构建验证
```

任何步骤失败 → 自动修复 → 重新验证，最多 5 轮。

---

## 定制配置

修改 `.claude/flutter-verify-config.json`：

```json
{
  "stateManagement": "bloc",        // riverpod / bloc / provider
  "test": {
    "coverageThreshold": 80
  },
  "build": {
    "platforms": ["android", "ios"]
  },
  "maxRetry": 3
}
```

---

## 前置要求

- Flutter SDK ≥ 3.0.0
- [Everything Claude Code](https://github.com/affaan-m/everything-claude-code) 已安装
- Claude Code 已安装
