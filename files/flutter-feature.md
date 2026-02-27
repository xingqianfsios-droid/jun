# /flutter-feature — Flutter 功能完整开发工作流

## 使用方式

```
/flutter-feature "功能描述"
```

## 示例

```
/flutter-feature "实现用户登录页面，支持邮箱密码登录和 Google 登录"
/flutter-feature "实现购物车功能，包含增删改查和本地持久化" --auto
/flutter-feature "修复首页列表滚动卡顿问题" --no-commit
```

---

## 工作流步骤

收到指令后**严格按顺序执行**，每步完成输出状态报告。

---

### STEP 1 — 架构规划 [PLAN]

调用 `planner` + `architect` 代理，输出：

**Flutter 专项规划内容：**
- Widget 树结构设计
- 状态管理方案（Riverpod / BLoC / Provider 选择）
- 涉及的 Layer（UI / Domain / Data）
- 需要新增的 Package
- 文件目录规划（遵循 Clean Architecture）

```
推荐目录结构：
lib/
  features/
    {feature_name}/
      presentation/
        pages/          # 页面级 Widget
        widgets/        # 复用 Widget
        providers/      # Riverpod providers (或 bloc/)
      domain/
        models/         # 数据模型
        repositories/   # 抽象接口
        usecases/       # 业务逻辑
      data/
        repositories/   # 接口实现
        datasources/    # 远程/本地数据源
```

**输出格式：**
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
[STEP 1/7] 📋 Flutter 架构规划
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
功能：{描述}
状态管理：Riverpod / BLoC / Provider
新增 Package：
  - {package_name}: {用途}

Widget 树：
  {PageWidget}
    └── {BodyWidget}
          ├── {ComponentA}
          └── {ComponentB}

文件清单：
  lib/features/{name}/...

⏸ 确认架构后继续？ [y/n]
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

---

### STEP 2 — 依赖安装 [DEPENDENCIES]

根据规划自动安装所需 Package：

```bash
# 自动执行
flutter pub add {packages}
flutter pub get
```

检查 `pubspec.yaml` 冲突，有冲突时暂停报告。

---

### STEP 3 — TDD 开发 [TDD]

调用 `tdd-guide` 代理，按 Flutter 测试层级执行：

**Flutter 三层测试策略：**

```
Unit Tests（单元测试）
  → 测试 UseCases、Repository、数据转换逻辑
  → 文件位置：test/features/{name}/domain/
  → 工具：mocktail / mockito

Widget Tests（Widget 测试）
  → 测试单个 Widget 渲染和交互
  → 文件位置：test/features/{name}/presentation/
  → 工具：flutter_test、WidgetTester

Integration Tests（集成测试，可选）
  → 测试完整用户流程
  → 文件位置：integration_test/
  → 工具：integration_test package
```

**RED → GREEN → REFACTOR 循环：**
1. 先写失败的 Unit Test
2. 实现 Domain 层通过测试
3. 写 Widget Test
4. 实现 Presentation 层
5. 重构优化

---

### STEP 4 — 保存检查点 [CHECKPOINT]

```bash
echo "{
  \"feature\": \"$FEATURE\",
  \"status\": \"dev-complete\",
  \"flutter_version\": \"$(flutter --version | head -1)\",
  \"time\": \"$(date -u +%Y-%m-%dT%H:%M:%SZ)\"
}" >> .claude/checkpoints.json
```

---

### STEP 5 — 反复验证循环 [VERIFY]

**Flutter 专项验证，循环执行直到全部通过：**

| 检查项 | 命令 | 说明 |
|--------|------|------|
| 单元+Widget 测试 | `flutter test` | 所有测试绿灯 |
| 代码分析 | `flutter analyze` | 零 Error，零 Warning |
| 格式检查 | `dart format --set-exit-if-changed .` | 代码格式规范 |
| 构建检查（Android）| `flutter build apk --debug` | 安卓构建通过 |
| 构建检查（iOS）| `flutter build ios --debug --no-codesign` | iOS 构建通过（Mac 上）|

**自动修复策略：**
- `flutter analyze` 报错 → 调用 `build-error-resolver` 修复
- 测试失败 → 分析失败原因，修复实现或测试
- 格式问题 → 自动运行 `dart format .`
- 构建失败 → 检查 `pubspec.yaml`、原生配置

**输出格式：**
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
[STEP 5/7] 🔄 验证循环（第 N 轮）
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
flutter test     ✓ 42 passed / ✗ 3 failed
flutter analyze  ✓ No issues
dart format      ✓ Formatted
build (Android)  ✓ / ✗
build (iOS)      ⏭ 跳过（非 Mac 环境）

→ 测试失败：正在分析并修复...
→ 全部通过：进入下一步 ✅
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

最多重试 **5 轮**，超出后暂停报告剩余问题。

---

### STEP 6 — 代码审查 [REVIEW]

调用 `code-reviewer` + `security-reviewer`，Flutter 专项检查：

**Flutter 代码质量清单：**
- [ ] Widget 是否正确拆分（单一职责）
- [ ] 是否存在不必要的 `setState` / `rebuild`
- [ ] `const` 构造函数是否尽可能使用
- [ ] 图片/资源是否正确缓存
- [ ] 异步操作是否正确处理（`mounted` 检查）
- [ ] 内存泄漏风险（`dispose` 是否完整）
- [ ] 硬编码字符串是否应提取为常量
- [ ] 是否有遗留 `print()` 调试语句

**安全检查：**
- [ ] API Key 是否暴露在代码中
- [ ] 用户数据是否加密存储
- [ ] HTTP 请求是否使用 HTTPS

---

### STEP 7 — Git 提交 [COMMIT]

按照 Flutter 项目的提交规范自动提交：

```bash
# 自动格式化后提交
dart format .
git add .
git commit -m "feat({feature_scope}): {自动生成描述}

- 新增 {Widget/Feature} 
- 测试覆盖：Unit ✓ Widget ✓
- flutter analyze: 0 issues"
```

最后自动运行 `/learn` 提取本次 Flutter 开发模式。

---

## 参数说明

| 参数 | 说明 |
|------|------|
| `--auto` | 全自动执行，跳过所有确认 |
| `--no-commit` | 验证通过后不提交 |
| `--skip-build` | 跳过构建验证（仅跑测试和 analyze）|
| `--platform=android\|ios\|web` | 指定构建平台 |
| `--state=riverpod\|bloc\|provider` | 指定状态管理方案 |
| `--max-retry=N` | 验证最大重试次数（默认 5）|

**示例：**
```
/flutter-feature "实现消息列表" --state=bloc --platform=android
/flutter-feature "修复登录 bug" --auto --skip-build
```
