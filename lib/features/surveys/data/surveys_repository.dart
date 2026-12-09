import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/survey.dart';

final surveysRepositoryProvider = Provider<SurveysRepository>(
  (ref) => SurveysRepository(ref.watch(dioProvider)),
);

/// `GET /surveys/my`, `POST /surveys/:id/submit` — `@Authorization(STUDENT)`.
/// Відкриті опитування групи студента з прапором `completed`.
class SurveysRepository {
  SurveysRepository(this._dio);

  final Dio _dio;

  /// Скільки опитувань ще не пройдено.
  Future<int> pendingCount() => guardApi(() async {
    final res = await _dio.get<List<dynamic>>('/surveys/my');
    return countPending(res.data ?? const []);
  });

  /// `GET /surveys/my` — новіші першими (сортування бекенду).
  Future<List<Survey>> list() => guardApi(() async {
    final res = await _dio.get<List<dynamic>>('/surveys/my');
    return [
      for (final s in res.data ?? const [])
        Survey.fromJson(Map<String, dynamic>.from(s as Map)),
    ];
  });

  /// `POST /surveys/:id/submit` → `{ ok: true }`. Пройти можна один раз;
  /// повтор, закрите опитування чи невалідна відповідь — 400 з поясненням.
  Future<void> submit(String surveyId, Map<String, dynamic> body) =>
      guardApi(() => _dio.post<void>('/surveys/$surveyId/submit', data: body));

  static int countPending(List<dynamic> items) =>
      items.whereType<Map>().where((s) => s['completed'] != true).length;
}
