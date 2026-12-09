import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/two_factor.dart';

final securityRepositoryProvider = Provider<SecurityRepository>(
  (ref) => SecurityRepository(ref.watch(dioProvider)),
);

/// Власна безпека акаунта (`@Authorization()` — будь-яка роль):
/// `/auth/2fa/*` і `/users/profile/*`.
class SecurityRepository {
  SecurityRepository(this._dio);

  final Dio _dio;

  /// `GET /auth/2fa/status`.
  Future<TwoFactorStatus> status() => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/auth/2fa/status');
    return TwoFactorStatus.fromJson(res.data!);
  });

  /// `POST /auth/2fa/totp/setup` — новий секрет; метод активується лише
  /// після [confirmTotp].
  Future<TotpSetup> startTotp() => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>('/auth/2fa/totp/setup');
    return TotpSetup.fromJson(res.data!);
  });

  /// `POST /auth/2fa/totp/verify-setup` `{ code }` → метод `TOTP`.
  Future<void> confirmTotp(String code) => guardApi(
    () => _dio.post<void>('/auth/2fa/totp/verify-setup', data: {'code': code}),
  );

  /// `POST /auth/2fa/totp/disable` `{ code }` — потрібен поточний код.
  Future<void> disableTotp(String code) => guardApi(
    () => _dio.post<void>('/auth/2fa/totp/disable', data: {'code': code}),
  );

  /// `POST /auth/2fa/email/enable` — код надсилатиметься на email при вході.
  Future<void> enableEmail() =>
      guardApi(() => _dio.post<void>('/auth/2fa/email/enable'));

  /// `PATCH /users/profile/change-password`
  /// `{ currentPassword, password, passwordRepeat }`. Невірний поточний
  /// пароль — 401 з повідомленням бекенду.
  Future<void> changePassword({
    required String currentPassword,
    required String password,
  }) => guardApi(
    () => _dio.patch<void>(
      '/users/profile/change-password',
      data: {
        'currentPassword': currentPassword,
        'password': password,
        'passwordRepeat': password,
      },
    ),
  );

  /// `POST /users/profile/email` `{ newEmail, password }` — лист із
  /// посиланням на нову адресу; email змінюється після переходу за ним.
  Future<void> requestEmailChange({
    required String newEmail,
    required String password,
  }) => guardApi(
    () => _dio.post<void>(
      '/users/profile/email',
      data: {'newEmail': newEmail.trim(), 'password': password},
    ),
  );
}
