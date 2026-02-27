# Flutter Verification Loop Skill

## 验证矩阵（按优先级）

### Level 1 — 阻断提交（必须全部通过）

```bash
# 1. 代码静态分析（最快，先跑）
flutter analyze --fatal-infos

# 2. 代码格式检查
dart format --set-exit-if-changed .

# 3. 所有测试
flutter test --reporter=compact

# 4. 构建验证（Android Debug，最慢放最后）
flutter build apk --debug --target-platform android-arm64
```

### Level 2 — 质量警告（不阻断但要记录）

```bash
# 测试覆盖率
flutter test --coverage
# 检查总覆盖率是否 ≥ 80%

# Dart 废弃 API 检查
dart fix --dry-run

# 依赖安全检查
flutter pub outdated
```

---

## 自动修复流程

### flutter analyze 失败

```
错误分类 → 修复策略：

INFO/WARNING  → 调用 build-error-resolver 逐条修复
ERROR         → 优先修复，可能阻断后续步骤
unused_import → 自动删除未使用 import
prefer_const  → 自动添加 const 关键字
```

### 格式检查失败

```bash
# 自动修复（直接运行，无需确认）
dart format .
```

### 测试失败

```
1. 读取失败的测试名和错误信息
2. 定位测试文件和被测代码
3. 判断：是实现有 bug 还是测试期望有误？
4. 修复实现代码
5. 重跑失败的测试验证修复
6. 全量跑测试确认无新增失败
```

### 构建失败

```
常见原因 → 修复方式：

Kotlin 版本冲突      → 检查 android/build.gradle
iOS Pod 冲突         → flutter clean && pod install
依赖版本冲突         → flutter pub upgrade
原生权限缺失         → 检查 AndroidManifest / Info.plist
生成代码过期         → flutter pub run build_runner build --delete-conflicting-outputs
```

---

## 验证循环控制

```
初始状态 → Round 1
  ↓ 失败
自动修复 → Round 2
  ↓ 仍失败
再次修复 → Round 3
  ...
  ↓ 超过 max_retry
暂停 → 输出剩余问题清单 → 等待人工介入

退出条件（成功）：
  ✅ flutter analyze: 0 errors, 0 warnings
  ✅ dart format: no changes needed  
  ✅ flutter test: all passed
  ✅ flutter build: succeeded

退出条件（失败）：
  ❌ 超过最大重试次数（默认 5）
  ❌ 同一错误连续出现 3 次（死循环检测）
  ❌ 用户手动中断
```

---

## 配置文件

项目根目录 `.claude/flutter-verify-config.json`：

```json
{
  "analyze": {
    "fatalInfos": false,
    "fatalWarnings": false
  },
  "test": {
    "coverage": true,
    "coverageThreshold": 80,
    "excludePatterns": ["**/*.g.dart", "**/*.freezed.dart"]
  },
  "build": {
    "platforms": ["android"],
    "flavor": null,
    "target": "lib/main.dart"
  },
  "maxRetry": 5,
  "autoFormat": true,
  "autoFixAnalyze": true
}
```

---

## 生成代码处理

项目使用 `build_runner` 时，验证前先确保生成代码是最新的：

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

以下生成文件不参与覆盖率统计：
- `*.g.dart`（json_serializable）
- `*.freezed.dart`（freezed）
- `*.gr.dart`（auto_route）
- `*.mocks.dart`（mockito 生成）
