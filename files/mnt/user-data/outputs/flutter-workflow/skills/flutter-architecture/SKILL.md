# Flutter Architecture Patterns Skill

## Clean Architecture 分层规范

### Domain Layer（纯 Dart，无 Flutter 依赖）

```dart
// Entity
class User extends Equatable {
  final String id;
  final String name;
  final String email;

  const User({required this.id, required this.name, required this.email});

  @override
  List<Object> get props => [id, name, email];
}

// Repository 接口（抽象）
abstract class UserRepository {
  Future<Either<Failure, User>> getUser(String id);
  Future<Either<Failure, void>> updateUser(User user);
}

// UseCase
class GetUserUseCase {
  final UserRepository repository;
  const GetUserUseCase(this.repository);

  Future<Either<Failure, User>> call(String id) {
    return repository.getUser(id);
  }
}
```

---

### Data Layer（实现 Domain 接口）

```dart
// DTO（数据传输对象）
class UserDto {
  final String id;
  final String name;
  final String email;

  factory UserDto.fromJson(Map<String, dynamic> json) => UserDto(
    id: json['id'],
    name: json['name'],
    email: json['email'],
  );

  User toDomain() => User(id: id, name: name, email: email);
}

// Repository 实现
class UserRepositoryImpl implements UserRepository {
  final UserRemoteDataSource remoteDataSource;
  final UserLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  const UserRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Either<Failure, User>> getUser(String id) async {
    if (await networkInfo.isConnected) {
      try {
        final dto = await remoteDataSource.getUser(id);
        await localDataSource.cacheUser(dto);
        return Right(dto.toDomain());
      } on ServerException catch (e) {
        return Left(ServerFailure(e.message));
      }
    } else {
      try {
        final dto = await localDataSource.getCachedUser(id);
        return Right(dto.toDomain());
      } on CacheException {
        return Left(const CacheFailure('无缓存数据'));
      }
    }
  }
}
```

---

### Presentation Layer（Riverpod）

```dart
// State 定义
@freezed
class UserState with _$UserState {
  const factory UserState.initial() = _Initial;
  const factory UserState.loading() = _Loading;
  const factory UserState.loaded(User user) = _Loaded;
  const factory UserState.error(String message) = _Error;
}

// Provider（StateNotifier）
@riverpod
class UserNotifier extends _$UserNotifier {
  @override
  UserState build() => const UserState.initial();

  Future<void> loadUser(String id) async {
    state = const UserState.loading();
    final result = await ref.read(getUserUseCaseProvider).call(id);
    state = result.fold(
      (failure) => UserState.error(failure.message),
      (user) => UserState.loaded(user),
    );
  }
}

// Widget
class UserProfilePage extends ConsumerWidget {
  final String userId;
  const UserProfilePage({required this.userId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(userNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('用户资料')),
      body: state.when(
        initial: () => const SizedBox.shrink(),
        loading: () => const Center(child: CircularProgressIndicator()),
        loaded: (user) => _UserContent(user: user),
        error: (msg) => _ErrorView(message: msg),
      ),
    );
  }
}
```

---

### Presentation Layer（BLoC）

```dart
// Events
abstract class AuthEvent {}
class LoginRequested extends AuthEvent {
  final String email;
  final String password;
  LoginRequested({required this.email, required this.password});
}
class LogoutRequested extends AuthEvent {}

// States
abstract class AuthState {}
class AuthInitial extends AuthState {}
class AuthLoading extends AuthState {}
class AuthSuccess extends AuthState {
  final User user;
  AuthSuccess(this.user);
}
class AuthFailure extends AuthState {
  final String message;
  AuthFailure(this.message);
}

// BLoC
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase loginUseCase;

  AuthBloc({required this.loginUseCase}) : super(AuthInitial()) {
    on<LoginRequested>(_onLoginRequested);
    on<LogoutRequested>(_onLogoutRequested);
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final result = await loginUseCase(
      LoginParams(email: event.email, password: event.password),
    );
    result.fold(
      (failure) => emit(AuthFailure(failure.message)),
      (user) => emit(AuthSuccess(user)),
    );
  }
}
```

---

## 依赖注入（get_it + injectable）

```dart
// 配置
@InjectableInit()
Future<void> configureDependencies() async => getIt.init();

// 注册
@lazySingleton
class ApiClient { ... }

@LazySingleton(as: UserRepository)
class UserRepositoryImpl implements UserRepository { ... }

@injectable
class GetUserUseCase { ... }

// 使用（Riverpod 中）
@riverpod
GetUserUseCase getUserUseCase(Ref ref) => getIt<GetUserUseCase>();
```

---

## 路由（go_router）

```dart
final router = GoRouter(
  initialLocation: '/login',
  routes: [
    GoRoute(
      path: '/login',
      builder: (_, __) => const LoginPage(),
    ),
    GoRoute(
      path: '/home',
      builder: (_, __) => const HomePage(),
      routes: [
        GoRoute(
          path: 'profile/:userId',
          builder: (_, state) => UserProfilePage(
            userId: state.pathParameters['userId']!,
          ),
        ),
      ],
    ),
  ],
  redirect: (context, state) {
    final isLoggedIn = /* check auth state */;
    if (!isLoggedIn && state.uri.path != '/login') return '/login';
    return null;
  },
);
```

---

## 错误处理标准模式

```dart
// Failure 基类
abstract class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object> get props => [message];
}

class ServerFailure extends Failure {
  const ServerFailure([super.message = '服务器错误']);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = '网络连接失败']);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = '本地数据读取失败']);
}
```
