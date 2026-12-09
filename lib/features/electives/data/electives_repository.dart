import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/elective.dart';

final electivesRepositoryProvider = Provider<ElectivesRepository>(
  (ref) => ElectivesRepository(ref.watch(dioProvider)),
);

/// Маршрути студента в `src/electives` (`@Authorization()`). Студента
/// бекенд визначає із сесії.
class ElectivesRepository {
  ElectivesRepository(this._dio);

  final Dio _dio;

  /// `GET /electives/my-blocks?academicYear` — блоки за планом групи
  /// (каталоги не в стані DRAFT).
  Future<List<ElectiveSeason>> blocks(String academicYear) =>
      guardApi(() async {
        final res = await _dio.get<List<dynamic>>(
          '/electives/my-blocks',
          queryParameters: {'academicYear': academicYear},
        );
        return [
          for (final s in res.data ?? const [])
            ElectiveSeason.fromJson(Map<String, dynamic>.from(s as Map)),
        ];
      });

  /// `GET /electives/my-selections?academicYear` — без скасованих.
  Future<List<ElectiveSelection>> selections(String academicYear) =>
      guardApi(() async {
        final res = await _dio.get<List<dynamic>>(
          '/electives/my-selections',
          queryParameters: {'academicYear': academicYear},
        );
        return [
          for (final s in res.data ?? const [])
            ElectiveSelection.fromJson(Map<String, dynamic>.from(s as Map)),
        ];
      });

  /// `POST /electives/selections` `{ seasonId, componentId }` (201).
  Future<void> select({required String seasonId, required String componentId}) =>
      guardApi(
        () => _dio.post<void>(
          '/electives/selections',
          data: {'seasonId': seasonId, 'componentId': componentId},
        ),
      );

  /// `DELETE /electives/selections/:id` — лише коли каталог `OPEN`.
  Future<void> cancel(String selectionId) =>
      guardApi(() => _dio.delete<void>('/electives/selections/$selectionId'));
}
