import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/app_notification.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(ref.watch(dioProvider)),
);

/// Сервер ще без модуля сповіщень (`/notifications/*` є лише на гілці
/// бекенду `feat/mobile-api`).
class NotificationsUnavailableException extends ApiException {
  const NotificationsUnavailableException()
    : super(
        'Сповіщення в застосунку поки недоступні: сервер ще не оновлено. '
        'Зміни в розкладі видно на екрані «Розклад».',
        statusCode: 404,
        code: 'notifications_unavailable',
      );
}

/// `/notifications/*` (будь-яка авторизована роль).
class NotificationsRepository {
  NotificationsRepository(this._dio);

  final Dio _dio;

  /// Маршрути списку, лічильника й налаштувань законно не дають 404 —
  /// 404 означає, що маршруту на сервері немає.
  Future<T> _guardFeature<T>(Future<T> Function() request) async {
    try {
      return await guardApi(request);
    } on ApiException catch (e) {
      if (e.statusCode == 404) throw const NotificationsUnavailableException();
      rethrow;
    }
  }

  /// `GET /notifications?cursor&limit&category` (limit 1…50, нові спочатку).
  Future<NotificationPage> list({
    String? cursor,
    NotificationCategory? category,
    int limit = 20,
  }) => _guardFeature(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/notifications',
      queryParameters: {
        'limit': limit,
        'cursor': ?cursor,
        'category': ?category?.name,
      },
    );
    return NotificationPage.fromJson(res.data!);
  });

  /// `GET /notifications/unread-count`.
  Future<int> unreadCount() => _guardFeature(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/notifications/unread-count',
    );
    return (res.data?['unreadCount'] as num?)?.toInt() ?? 0;
  });

  /// `PATCH /notifications/:id/read` (повторно — без змін; чуже — 404).
  Future<void> markRead(String id) =>
      guardApi(() => _dio.patch<void>('/notifications/$id/read'));

  /// `POST /notifications/read-all` → `{ updated }`.
  Future<int> markAllRead() => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/notifications/read-all',
    );
    return (res.data?['updated'] as num?)?.toInt() ?? 0;
  });

  /// `GET /notifications/preferences`.
  Future<NotificationPreferences> preferences() => _guardFeature(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/notifications/preferences',
    );
    return NotificationPreferences.fromJson(res.data!);
  });

  /// `PATCH /notifications/preferences` — часткове оновлення.
  Future<NotificationPreferences> updatePreferences(
    Map<String, Object> patch,
  ) => guardApi(() async {
    final res = await _dio.patch<Map<String, dynamic>>(
      '/notifications/preferences',
      data: patch,
    );
    return NotificationPreferences.fromJson(res.data!);
  });

  /// `POST /notifications/devices` `{ token, platform, appVersion }` —
  /// upsert за токеном (чужий токен перепризначається поточному акаунту).
  Future<void> registerDevice({
    required String token,
    required String platform,
    String? appVersion,
  }) => guardApi(
    () => _dio.post<void>(
      '/notifications/devices',
      data: {'token': token, 'platform': platform, 'appVersion': ?appVersion},
    ),
  );

  /// `DELETE /notifications/devices/:token` (204).
  Future<void> removeDevice(String token) => guardApi(
    () => _dio.delete<void>(
      '/notifications/devices/${Uri.encodeComponent(token)}',
    ),
  );
}
