# Flutter 测试规范

## 三层测试策略

### Layer 1：Unit Tests（单元测试）

**测试目标：** UseCases、Repository 实现、数据模型、工具函数

```dart
// 示例：UseCase 测试
void main() {
  late GetUserUseCase useCase;
  late MockUserRepository mockRepository;

  setUp(() {
    mockRepository = MockUserRepository();
    useCase = GetUserUseCase(mockRepository);
  });

  group('GetUserUseCase', () {
    test('成功获取用户时返回 Right(User)', () async {
      // Arrange
      final user = User(id: '1', name: 'Test');
      when(() => mockRepository.getUser('1'))
          .thenAnswer((_) async => Right(user));

      // Act
      final result = await useCase(GetUserParams(id: '1'));

      // Assert
      expect(result, Right(user));
      verify(() => mockRepository.getUser('1')).called(1);
    });

    test('仓库失败时返回 Left(Failure)', () async {
      when(() => mockRepository.getUser(any()))
          .thenAnswer((_) async => Left(ServerFailure()));

      final result = await useCase(GetUserParams(id: '1'));

      expect(result, isA<Left>());
    });
  });
}
```

**文件位置：** `test/features/{name}/domain/usecases/`
**Mock 工具：** `mocktail`

---

### Layer 2：Widget Tests（Widget 测试）

**测试目标：** 单个 Widget 渲染、用户交互、状态变化

```dart
// 示例：登录页面 Widget 测试
void main() {
  group('LoginPage', () {
    testWidgets('初始状态正确渲染所有元素', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(home: LoginPage()),
        ),
      );

      // 验证关键 Widget 存在
      expect(find.text('登录'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.byType(ElevatedButton), findsOneWidget);
    });

    testWidgets('邮箱格式错误时显示验证错误', (tester) async {
      await tester.pumpWidget(
        ProviderScope(child: MaterialApp(home: LoginPage())),
      );

      await tester.enterText(
        find.byKey(const Key('email_field')),
        'invalid-email',
      );
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(find.text('请输入有效的邮箱地址'), findsOneWidget);
    });

    testWidgets('加载状态显示 CircularProgressIndicator', (tester) async {
      // 覆写 provider 返回 loading 状态
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            loginProvider.overrideWith((_) => const AsyncLoading()),
          ],
          child: MaterialApp(home: LoginPage()),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}
```

**文件位置：** `test/features/{name}/presentation/`
**Key 规范：** 所有可交互 Widget 必须设置 `Key`

---

### Layer 3：Integration Tests（集成测试）

**测试目标：** 完整用户流程，接近真实使用场景

```dart
// 示例：登录完整流程
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('完整登录流程', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    // 1. 进入登录页
    expect(find.byType(LoginPage), findsOneWidget);

    // 2. 输入凭证
    await tester.enterText(find.byKey(const Key('email_field')), 'test@test.com');
    await tester.enterText(find.byKey(const Key('password_field')), 'password123');

    // 3. 点击登录
    await tester.tap(find.byKey(const Key('login_button')));
    await tester.pumpAndSettle();

    // 4. 验证跳转到首页
    expect(find.byType(HomePage), findsOneWidget);
  });
}
```

**文件位置：** `integration_test/`
**运行命令：** `flutter test integration_test/`

---

## 测试运行命令

```bash
# 运行所有单元和 Widget 测试
flutter test

# 运行并查看覆盖率
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html

# 运行特定文件
flutter test test/features/auth/

# 运行集成测试
flutter test integration_test/

# 运行测试并监听变化（开发时）
flutter test --watch  # 需要 test_watch 插件
```

---

## Mock 规范（使用 mocktail）

```dart
// 定义 Mock
class MockUserRepository extends Mock implements UserRepository {}
class MockAuthService extends Mock implements AuthService {}

// 在测试中使用
setUp(() {
  registerFallbackValue(FakeUser());  // 用于 any() 匹配复杂对象
});
```

**禁止：** 手写 Mock 类（`class FakeRepo implements Repo { ... }`），统一使用 `mocktail`

---

## 覆盖率目标

| 层级 | 目标覆盖率 |
|------|-----------|
| Domain（UseCases/Models）| ≥ 90% |
| Data（Repository 实现）| ≥ 75% |
| Presentation（Widget）| ≥ 70%（关键页面 ≥ 85%）|
| **整体** | **≥ 80%** |
