import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/admin_models.dart';
import '../domain/user_forms.dart';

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

  /// `POST /admin/users` `{ email, role, studentId?, teacherId? }` — сервер
  /// генерує тимчасовий пароль, надсилає його листом і прив'язує записи
  /// студента/викладача (409 — email або запис уже зайняті).
  Future<AdminUser> createUser(Map<String, Object> body) => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/admin/users',
      data: body,
    );
    return AdminUser.fromJson(res.data!);
  });

  /// `PATCH /admin/users/:id` `{ email?, role? }` (`UpdateUserByAdminDto`).
  Future<AdminUser> updateUser(String id, Map<String, Object> patch) =>
      guardApi(() async {
        final res = await _dio.patch<Map<String, dynamic>>(
          '/admin/users/$id',
          data: patch,
        );
        return AdminUser.fromJson(res.data!);
      });

  /// `PATCH /admin/users/:id/teacher` `{ teacherId }` — прив'язати картку
  /// викладача (попередня звільняється) або відв'язати (`null`).
  Future<AdminUser> linkTeacher(String id, String? teacherId) =>
      guardApi(() async {
        final res = await _dio.patch<Map<String, dynamic>>(
          '/admin/users/$id/teacher',
          data: {'teacherId': teacherId},
        );
        return AdminUser.fromJson(res.data!);
      });

  /// `GET /admin/unlinked-students` — студенти без акаунта (за ПІБ).
  Future<List<UnlinkedStudent>> unlinkedStudents() => guardApi(() async {
    final res = await _dio.get<List<dynamic>>('/admin/unlinked-students');
    return [
      for (final s in res.data ?? const [])
        UnlinkedStudent.fromJson(Map<String, dynamic>.from(s as Map)),
    ];
  });

  /// `GET /admin/unlinked-teachers` — картки викладачів без акаунта.
  Future<List<UnlinkedTeacher>> unlinkedTeachers() => guardApi(() async {
    final res = await _dio.get<List<dynamic>>('/admin/unlinked-teachers');
    return [
      for (final t in res.data ?? const [])
        UnlinkedTeacher.fromJson(Map<String, dynamic>.from(t as Map)),
    ];
  });
}
