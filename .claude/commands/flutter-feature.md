---
description: Flutter 功能完整开发工作流（规划→实现→验证→审查→提交）
argument-hint: "功能描述" [--auto] [--no-commit] [--skip-build]
---

# /flutter-feature — Flutter 功能完整开发工作流

收到功能需求后，**严格按以下 7 步顺序执行**，每步完成后输出状态报告。

功能需求：$ARGUMENTS

---

## STEP 1 — 架构规划 [PLAN]

使用 Task 工具并行启动 `planner` 和 `architect` 子代理，分析当前代码库后输出：

- Widget 树结构设计
- 状态管理方案（本项目使用 GetX）
- 涉及的 Layer（UI / Domain / Engine）
- 需要新增或修改的文件清单
- 风险点与依赖分析

**输出格式：**
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
[STEP 1/7] 📋 Flutter 架构规划
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
功能：{描述}
状态管理：GetX
文件清单：
  - {文件路径}: {修改说明}
风险点：
  - {风险描述}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

除非参数包含 `--auto`，否则**暂停并询问用户确认**后再继续。

---

## STEP 2 — 依赖安装 [DEPENDENCIES]

如果规划中需要新增 Package：
```bash
flutter pub add {packages}
flutter pub get
```

如果无需新增依赖，跳过本步骤。

检查 `pubspec.yaml` 是否有冲突，有冲突时暂停报告。

---

## STEP 3 — 实现功能 [IMPLEMENT]

根据 STEP 1 的规划：

1. 按照 CLAUDE.md 中的项目规范和架构要求实现功能
2. 遵循现有代码模式（GetX 状态管理、Freezed 数据模型）
3. 使用 TaskCreate 追踪每个子任务进度
4. 可并行启动多个 Task 子代理处理独立模块
5. 每完成一个子任务用 TaskUpdate 标记完成

实现过程中严格遵循：
- 棋子 Widget 尺寸 = 网格单元格的 80%-85%
- 不可遮挡轨道线（铁路 4.0dp 黑底白虚线、公路 1.5dp 细实线）
- 暗棋模式：未翻开棋子使用中性色，翻开后显示阵营色
- Fisher-Yates 全局洗牌随机排列

---

## STEP 4 — 反复验证循环 [VERIFY]

**Flutter 专项验证，循环执行直到全部通过（最多 5 轮）：**

| 检查项 | 命令 |
|--------|------|
| 代码分析 | `flutter analyze` |
| 格式检查 | `dart format --set-exit-if-changed .` |
| 构建检查 | `flutter build apk --debug`（如有 `--skip-build` 则跳过）|

**自动修复策略：**
- `flutter analyze` 报错 → 启动 `build-error-resolver` 子代理修复
- 格式问题 → 自动运行 `dart format .`
- 构建失败 → 检查 `pubspec.yaml` 和原生配置

**输出格式：**
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
[STEP 4/7] 🔄 验证循环（第 N 轮）
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
flutter analyze  ✓ / ✗
dart format      ✓ / ✗
build (Android)  ✓ / ✗ / ⏭
→ 全部通过：进入下一步 ✅
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

最多重试 **5 轮**，超出后暂停并报告剩余问题。

---

## STEP 5 — 代码审查 [REVIEW]

并行启动 `code-reviewer` 和 `security-reviewer` 子代理。

**Flutter 代码质量清单：**
- [ ] Widget 是否正确拆分（单一职责）
- [ ] 是否存在不必要的 `setState` / `rebuild`
- [ ] `const` 构造函数是否尽可能使用
- [ ] 异步操作是否正确处理（`mounted` 检查）
- [ ] 内存泄漏风险（`dispose` 是否完整）
- [ ] 硬编码字符串是否应提取为常量
- [ ] 是否有遗留 `print()` 调试语句

**安全检查：**
- [ ] API Key 是否暴露在代码中
- [ ] 无硬编码密钥

修复 CRITICAL 和 HIGH 级别问题。MEDIUM 级别问题如果参数含 `--auto` 则自动修复，否则询问用户。

---

## STEP 6 — 再次验证 [RE-VERIFY]

如果 STEP 5 修复了任何代码，重新执行 STEP 4 的验证循环，确保修复未引入新问题。

如果 STEP 5 无修改，跳过此步。

---

## STEP 7 — Git 提交 [COMMIT]

如果参数包含 `--no-commit`，跳过本步骤，输出最终报告后结束。

否则执行：

1. 运行 `dart format .` 确保格式一致
2. 使用 `git status` 和 `git diff` 分析所有变更
3. 使用 `git log --oneline -5` 参考最近的提交风格
4. 按文件逐个 `git add`（不使用 `git add .`）
5. 生成 conventional commit 格式的提交信息：

```
feat({scope}): {简短描述}

- {变更点 1}
- {变更点 2}
- flutter analyze: 0 issues
```

6. 创建 commit

**最终输出：**
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
[COMPLETE] ✅ 功能开发完成
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
功能：{描述}
修改文件：{N} 个
新增文件：{N} 个
提交：{commit hash} {commit message}
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```
