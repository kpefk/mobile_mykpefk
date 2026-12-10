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
  /// закрив вибір акаунта. Для акаунта з 2FA Google — лише перший фактор:
  /// повертає [TwoFactorRequired] і запам'ятовує незавершений вхід у
  /// [pendingLoginProvider] (далі — екран коду, як після пароля).
  Future<LoginResult> loginWithGoogle() async {
    final credential = await ref
        .read(googleAuthServiceProvider)
        .obtainIdToken();
    final result = await _repo.loginWithGoogle(credential.idToken);
    switch (result) {
      case LoginSuccess(:final user):
        state = AsyncData(user);
      case TwoFactorRequired(:final method):
        ref
            .read(pendingLoginProvider.notifier)
            .set(
              PendingLogin.google(
                email: credential.email,
                googleIdToken: credential.idToken,
                method: method,
              ),
            );
    }
    return result;
  }

  /// Другий крок входу: код 2FA для незавершеного входу паролем чи Google.
  Future<LoginResult> confirmTwoFactor(PendingLogin pending, String code) {
    final token = pending.googleIdToken;
    return token != null
        ? _completeGoogle(token, code)
        : login(email: pending.email, password: pending.password!, code: code);
  }

  /// Новий код на пошту: повтор першого кроку без коду (бекенд надсилає
  /// лист і знову відповідає «потрібен код»).
  Future<void> resendTwoFactor(PendingLogin pending) async {
    final token = pending.googleIdToken;
    if (token != null) {
      await _repo.loginWithGoogle(token);
    } else {
      await _repo.login(email: pending.email, password: pending.password!);
    }
  }

  Future<LoginResult> _completeGoogle(String idToken, String code) async {
    final result = await _repo.loginWithGoogle(idToken, code: code);
    if (result is LoginSuccess) state = AsyncData(result.user);
    return result;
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

/// Незавершений вхід між першим кроком (пароль або Google) і кодом 2FA.
/// Живе лише в пам'яті й очищається після входу або виходу з потоку.
class PendingLogin {
  /// Перший крок — email і пароль.
  const PendingLogin({
    required this.email,
    required String this.password,
    required this.method,
  }) : googleIdToken = null;

  /// Перший крок — Google: на другому кроці бекенд чекає той самий ID-токен
  /// разом із кодом (`POST /auth/oauth/google/mobile {idToken, code}`).
  const PendingLogin.google({
    required this.email,
    required String this.googleIdToken,
    required this.method,
  }) : password = null;

  /// Пошта акаунта (для підказки «код надіслано на …»).
  final String email;
  final String? password;
  final String? googleIdToken;
  final TwoFactorMethod method;

  bool get viaGoogle => googleIdToken != null;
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
