# Flutter 编码规范

## 强制规则（违反则拒绝提交）

### 1. Widget 设计

**必须遵守：**
- 单个 Widget 文件不超过 200 行，超出则拆分
- 能用 `const` 的地方必须用 `const`
- `StatefulWidget` 中必须实现完整的 `dispose()`
- 异步操作后访问 `context` 前必须检查 `mounted`

```dart
// ✅ 正确
if (mounted) {
  setState(() { ... });
}

// ❌ 错误
await someAsyncOp();
setState(() { ... }); // 可能已 unmounted
```

### 2. 状态管理

**Riverpod（推荐）：**
- Provider 定义统一放在 `presentation/providers/` 目录
- 禁止在 Widget 内直接持有业务状态
- 使用 `AsyncValue` 处理加载/错误状态

**BLoC：**
- Event/State 命名遵循 `{Feature}{Action}Event` / `{Feature}{Action}State`
- BLoC 不得包含 UI 逻辑
- 必须处理所有 State（initial / loading / success / failure）

### 3. 目录结构

严格遵守 Clean Architecture 分层：

```
lib/
  features/
    {feature}/
      presentation/   # 只包含 Widget、Provider/BLoC
      domain/         # 纯 Dart，无 Flutter 依赖
      data/           # 实现 domain 接口
  core/
    network/          # HTTP 客户端配置
    storage/          # 本地存储
    theme/            # 主题配置
    utils/            # 工具函数
    constants/        # 常量
  shared/
    widgets/          # 全局复用 Widget
```

**禁止：**
- 在 `domain` 层 import Flutter 包（只能用纯 Dart）
- 在 `presentation` 层直接调用 API
- 跨 Feature 直接 import 内部文件（通过接口通信）

### 4. 命名规范

| 类型 | 规范 | 示例 |
|------|------|------|
| 文件名 | snake_case | `user_login_page.dart` |
| 类名 | PascalCase | `UserLoginPage` |
| 变量/方法 | camelCase | `getUserData()` |
| 常量 | camelCase（k 前缀可选）| `kPrimaryColor` |
| Private | _ 前缀 | `_buildHeader()` |

### 5. 禁止事项

- ❌ 禁止使用 `print()`，统一使用 `debugPrint()` 或日志库
- ❌ 禁止硬编码颜色值，使用 `Theme.of(context).colorScheme`
- ❌ 禁止硬编码字符串（国际化场景），提取到 `l10n`
- ❌ 禁止在 `build()` 方法中执行耗时操作
- ❌ 禁止忽略 `async` 函数的返回值（使用 `unawaited` 明确标注）

### 6. 性能规范

- 列表必须使用 `ListView.builder`，禁止 `ListView` + children 渲染大列表
- 图片必须指定 `width` / `height` 或使用 `Expanded`
- 网络图片使用 `cached_network_image`
- 避免在 `build()` 中创建对象（会每帧重建）

```dart
// ✅ 正确 - 提取到 const
const EdgeInsets padding = EdgeInsets.all(16);

// ❌ 错误 - 每次 build 都创建新对象
Widget build(BuildContext context) {
  return Padding(padding: EdgeInsets.all(16), ...);
}
```

### 7. 测试规范

- 每个 UseCase 必须有对应单元测试
- 每个页面 Widget 必须有基础 Widget 测试（至少验证能正常渲染）
- Mock 使用 `mocktail`，禁止手写 Mock 类
- 测试覆盖率目标：Unit Tests ≥ 80%

### 8. pubspec.yaml 规范

- 依赖版本使用 `^` 语义化版本
- `dev_dependencies` 和 `dependencies` 严格分离
- 不使用的 Package 及时移除
- 添加新 Package 前检查：活跃维护？pub.dev 评分 > 100？
