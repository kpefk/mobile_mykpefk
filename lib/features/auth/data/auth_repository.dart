import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/app_user.dart';

/// Спосіб другого фактора, який вимагає бекенд під час входу.
enum TwoFactorMethod { email, totp }

/// Результат `POST /auth/login`.
sealed class LoginResult {
  const LoginResult();
}

class LoginSuccess extends LoginResult {
  const LoginSuccess(this.user);
  final AppUser user;
}

class TwoFactorRequired extends LoginResult {
  const TwoFactorRequired(this.method, this.message);
  final TwoFactorMethod method;
  final String message;
}

/// Дані форми реєстрації студента (`RegisterStudentDto`).
class RegistrationData {
  const RegistrationData({
    required this.email,
    required this.password,
    required this.consent,
    this.rnokpp,
    this.noRnokpp = false,
    this.ticketSerial,
    this.ticketNumber,
    this.noStudentTicket = false,
    this.passportSerial,
    this.passportNumber,
  });

  final String email;
  final String password;
  final bool consent;
  final String? rnokpp;
  final bool noRnokpp;
  final String? ticketSerial;
  final String? ticketNumber;
  final bool noStudentTicket;
  final String? passportSerial;
  final String? passportNumber;

  Map<String, dynamic> toJson() => {
    'email': email,
    'password': password,
    'consent': consent,
    if (noRnokpp) 'no_rnokpp': true else 'rnokpp': rnokpp,
    if (noStudentTicket)
      'no_student_ticket': true
    else ...{
      'serial_ticket': ticketSerial,
      'number_ticket': ticketNumber,
    },
    if (passportNumber != null && passportNumber!.isNotEmpty) ...{
      'serial_passport': passportSerial ?? '',
      'number_passport': passportNumber,
    },
  };
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(dioProvider), ref.watch(cookieJarProvider)),
);

/// Маршрути `/auth/*` бекенду. Сесія — cookie, її веде [CookieJar].
class AuthRepository {
  AuthRepository(this._dio, this._cookies);

  final Dio _dio;
  final CookieJar _cookies;

  /// Поточний користувач або `null`, якщо сесії немає (401).
  Future<AppUser?> fetchProfile() async {
    try {
      final res = await guardApi(
        () => _dio.get<Map<String, dynamic>>('/auth/profile'),
      );
      return AppUser.fromJson(res.data!);
    } on ApiException catch (e) {
      if (e.isUnauthorized) return null;
      rethrow;
    }
  }

  /// Вхід email + пароль. Без [code] для акаунта з 2FA бекенд повертає
  /// `{ message }` (і для email-методу одразу надсилає лист із кодом).
  Future<LoginResult> login({
    required String email,
    required String password,
    String? code,
  }) async {
    final res = await guardApi(
      () => _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'email': email, 'password': password, 'code': ?code},
      ),
    );
    final data = res.data!;
    final user = data['user'];
    if (user is Map<String, dynamic>) {
      return LoginSuccess(AppUser.fromJson(user));
    }
    final message = data['message'] as String? ?? '';
    // Бекенд розрізняє методи лише текстом повідомлення: для TOTP воно
    // згадує застосунок Authenticator, для email — пошту.
    final method = message.contains('Authenticator')
        ? TwoFactorMethod.totp
        : TwoFactorMethod.email;
    return TwoFactorRequired(method, message);
  }

  /// Вхід через Google: ID-токен із нативного Google Sign-In.
  ///
  /// Для акаунта з 2FA бекенд без [code] відповідає 401 `two_factor_required`
  /// з полем `method` (для EMAIL — уже надіслав код на пошту). Тоді вхід
  /// завершується повторним запитом із тим самим [idToken] і [code];
  /// повтор без коду надсилає новий лист.
  Future<LoginResult> loginWithGoogle(String idToken, {String? code}) async {
    try {
      final res = await guardApi(
        () => _dio.post<Map<String, dynamic>>(
          '/auth/oauth/google/mobile',
          data: {'idToken': idToken, 'code': ?code},
        ),
      );
      return LoginSuccess(
        AppUser.fromJson(res.data!['user'] as Map<String, dynamic>),
      );
    } on ApiException catch (e) {
      if (e.code != 'two_factor_required') rethrow;
      final method = e.details['method'] == 'TOTP'
          ? TwoFactorMethod.totp
          : TwoFactorMethod.email;
      return TwoFactorRequired(method, e.message);
    }
  }

  /// Реєстрація студента. Після успіху бекенд одразу відкриває сесію.
  Future<AppUser> register(RegistrationData data) async {
    final res = await guardApi(
      () => _dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: data.toJson(),
      ),
    );
    return AppUser.fromJson(res.data!['user'] as Map<String, dynamic>);
  }

  /// Надсилає лист із посиланням для скидання пароля. Бекенд відповідає
  /// однаково незалежно від того, чи існує акаунт.
  Future<void> requestPasswordReset(String email) => guardApi(
    () => _dio.post<void>(
      '/auth/password-recovery/reset',
      data: {'email': email},
    ),
  );

  /// Встановлює новий пароль за токеном із листа.
  Future<void> setNewPassword({
    required String token,
    required String password,
  }) => guardApi(
    () => _dio.post<void>(
      '/auth/password-recovery/new/${Uri.encodeComponent(token)}',
      data: {'password': password},
    ),
  );

  /// Завершує сесію. Помилка мережі не заважає вийти локально.
  Future<void> logout() async {
    try {
      await _dio.post<void>('/auth/logout');
    } on DioException {
      // Бекенд недоступний — сесія однаково видаляється локально нижче.
    } finally {
      await _cookies.deleteAll();
    }
  }
}
