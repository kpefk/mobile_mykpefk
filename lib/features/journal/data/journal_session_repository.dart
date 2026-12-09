import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/utils/date_format.dart';
import '../domain/lesson_session.dart';

final journalSessionRepositoryProvider = Provider<JournalSessionRepository>(
  (ref) => JournalSessionRepository(ref.watch(dioProvider)),
);

/// Журнал заняття: маршрути `/attendance/*` бекенду (ролі викладача й
/// керівництва; викладач — лише власні заняття, до 30 днів у минуле
/// в межах поточного семестру, майбутні дати — 403).
class JournalSessionRepository {
  JournalSessionRepository(this._dio);

  final Dio _dio;

  /// `GET /attendance/lessons?date=` — власні заняття на дату.
  Future<List<LessonSlot>> lessons(DateTime date) => guardApi(() async {
    final res = await _dio.get<List<dynamic>>(
      '/attendance/lessons',
      queryParameters: {'date': AppDateFormat.isoDate(date)},
    );
    return [
      for (final l in res.data ?? const [])
        LessonSlot.fromJson(Map<String, dynamic>.from(l as Map)),
    ];
  });

  /// `POST /attendance/sessions` — відкрити або створити сторінку журналу.
  Future<LessonSession> open(String scheduleEntryId, DateTime date) =>
      guardApi(() async {
        final res = await _dio.post<Map<String, dynamic>>(
          '/attendance/sessions',
          data: {
            'scheduleEntryId': scheduleEntryId,
            'date': AppDateFormat.isoDate(date),
          },
        );
        return LessonSession.fromJson(res.data!);
      });

  /// `PATCH /attendance/sessions/:id` — тема заняття (до 500 символів).
  Future<LessonSession> updateTopic(String sessionId, String topic) =>
      guardApi(() async {
        final res = await _dio.patch<Map<String, dynamic>>(
          '/attendance/sessions/$sessionId',
          data: {'topic': topic},
        );
        return LessonSession.fromJson(res.data!);
      });

  /// `PUT /attendance/sessions/:id/records` — відмітки й оцінки.
  Future<LessonSession> saveRecords(
    String sessionId,
    Map<String, dynamic> body,
  ) => guardApi(() async {
    final res = await _dio.put<Map<String, dynamic>>(
      '/attendance/sessions/$sessionId/records',
      data: body,
    );
    return LessonSession.fromJson(res.data!);
  });

  /// `POST /attendance/sessions/:id/carry-over` — відмітки з попередньої пари.
  Future<LessonSession> carryOver(String sessionId) => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/attendance/sessions/$sessionId/carry-over',
    );
    return LessonSession.fromJson(res.data!);
  });
}
