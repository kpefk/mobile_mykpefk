import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/admin_models.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(dioProvider)),
);

/// Маршрути адміністратора (`@Authorization(UserRole.ADMINISTRATOR)`).
class AdminRepository {
  AdminRepository(this._dio);

  final Dio _dio;

  /// `GET /admin/dashboard-stats`.
  Future<AdminStats> stats() => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/admin/dashboard-stats');
    return AdminStats.fromJson(res.data!);
  });

  /// `GET /admin/users` — усі користувачі (новіші першими), без пагінації.
  Future<List<AdminUser>> users() => guardApi(() async {
    final res = await _dio.get<List<dynamic>>('/admin/users');
    return [
      for (final u in res.data ?? const [])
        AdminUser.fromJson(Map<String, dynamic>.from(u as Map)),
    ];
  });

  /// `GET /admin/users/:id`.
  Future<AdminUser> user(String id) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/admin/users/$id');
    return AdminUser.fromJson(res.data!);
  });

  /// `PATCH /users/:id/reset-password` — сервер генерує тимчасовий пароль,
  /// надсилає його листом користувачу й ставить `isFirstLogin = true`.
  /// Пароль у відповіді не повертається.
  Future<void> resetPassword(String id) =>
      guardApi(() => _dio.patch<void>('/users/$id/reset-password'));

  /// `POST /users/:id/2fa/reset` — вимикає 2FA й видаляє TOTP-секрет.
  Future<void> resetTwoFactor(String id) =>
      guardApi(() => _dio.post<void>('/users/$id/2fa/reset'));

  /// `DELETE /admin/users/:id` — деактивація (`isActive = false`), запис не
  /// видаляється.
  Future<void> deactivate(String id) =>
      guardApi(() => _dio.delete<void>('/admin/users/$id'));

  /// `PATCH /admin/users/:id` `{ isActive: true }` — повторна активація.
  Future<void> activate(String id) => guardApi(
    () => _dio.patch<void>('/admin/users/$id', data: {'isActive': true}),
  );
}
