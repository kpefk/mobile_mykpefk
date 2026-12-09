import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/utils/date_format.dart';
import '../domain/schedule.dart';

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ScheduleRepository(ref.watch(dioProvider)),
);

/// Сервер ще не має `GET /schedule/me` (маршрут є лише на гілці бекенду
/// `feat/mobile-api`) — показуємо зрозуміле пояснення замість «Не знайдено».
class ScheduleUnavailableException extends ApiException {
  const ScheduleUnavailableException()
    : super(
        'Розклад у застосунку поки недоступний: сервер ще не підтримує '
        'мобільний розклад. Перегляньте розклад у вебкабінеті.',
        statusCode: 404,
        code: 'schedule_me_unavailable',
      );
}

/// `GET /schedule/me?from=YYYY-MM-DD&to=YYYY-MM-DD` (до 31 дня включно).
class ScheduleRepository {
  ScheduleRepository(this._dio);

  final Dio _dio;

  Future<MySchedule> fetch(DateTime from, DateTime to) async {
    try {
      return await guardApi(() async {
        final res = await _dio.get<Map<String, dynamic>>(
          '/schedule/me',
          queryParameters: {
            'from': AppDateFormat.isoDate(from),
            'to': AppDateFormat.isoDate(to),
          },
        );
        return MySchedule.fromJson(res.data!);
      });
    } on ApiException catch (e) {
      if (e.statusCode == 404) throw const ScheduleUnavailableException();
      rethrow;
    }
  }
}
