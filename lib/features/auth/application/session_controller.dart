import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../data/google_auth_service.dart';
import '../domain/app_user.dart';
import '../../notifications/application/push_registration.dart';

/// Сесія користувача: `null` — не авторизований, `AsyncLoading` — перевірка
/// збереженої cookie під час запуску. Маршрутизатор перенаправляє за цим станом.
final sessionProvider = AsyncNotifierProvider<SessionController, AppUser?>(
  SessionController.new,
  // Без автоповтору: якщо бекенд недоступний, splash одразу показує помилку
  // й кнопку «Спробувати ще раз», а не крутить індикатор хвилину.
  retry: (_, _) => null,
);

class SessionController extends AsyncNotifier<AppUser?> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<AppUser?> build() => _repo.fetchProfile();

  /// Вхід email + пароль (+ код 2FA на другому кроці).
  /// [LoginSuccess] одразу відкриває сесію.
  Future<LoginResult> login({
    required String email,
    required String password,
    String? code,
  }) async {
    final result = await _repo.login(
      email: email,
      password: password,
      code: code,
    );
    if (result is LoginSuccess) state = AsyncData(result.user);
    return result;
  }

  /// Вхід через Google. Кидає [GoogleSignInCancelled], якщо користувач
  /// закрив вибір акаунта.
  Future<void> loginWithGoogle() async {
    final idToken = await ref.read(googleAuthServiceProvider).obtainIdToken();
    final user = await _repo.loginWithGoogle(idToken);
    state = AsyncData(user);
  }

  Future<void> register(RegistrationData data) async {
    final user = await _repo.register(data);
    state = AsyncData(user);
  }

  Future<void> logout() async {
    // Поки сесія жива — прибрати FCM-токен цього телефона з акаунта
    // (best-effort, помилки й 404 на старому сервері ігноруються).
    await ref.read(pushRegistrationProvider).unregister();
    await _repo.logout();
    state = const AsyncData(null);
  }

  /// Перечитати профіль без стану завантаження (напр. після того, як
  /// адміністратор змінив власний акаунт). Помилки ігноруються.
  Future<void> reload() async {
    try {
      final user = await _repo.fetchProfile();
      if (user != null) state = AsyncData(user);
    } on Object {
      // Лишаємо попередній стан: наступний вхід підхопить зміни.
    }
  }

  /// Повторна перевірка сесії (напр. після помилки мережі під час запуску).
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_repo.fetchProfile);
  }
}

/// Облікові дані між кроком «пароль» і кроком «код 2FA».
/// Живуть лише в пам'яті й очищаються після входу або виходу з потоку.
class PendingLogin {
  const PendingLogin({
    required this.email,
    required this.password,
    required this.method,
  });

  final String email;
  final String password;
  final TwoFactorMethod method;
}

final pendingLoginProvider =
    NotifierProvider<PendingLoginNotifier, PendingLogin?>(
      PendingLoginNotifier.new,
    );

class PendingLoginNotifier extends Notifier<PendingLogin?> {
  @override
  PendingLogin? build() => null;

  void set(PendingLogin value) => state = value;
  void clear() => state = null;
}

/// Id поточного користувача. Провайдери даних (розклад, оцінки, профіль)
/// стежать за ним, щоб після виходу чи входу іншим акаунтом кеш попереднього
/// користувача не показувався.
final currentUserIdProvider = Provider<String?>(
  (ref) => ref.watch(sessionProvider.select((s) => s.value?.id)),
);
