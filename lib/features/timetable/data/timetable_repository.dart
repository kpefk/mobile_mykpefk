import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/timetable.dart';

final timetableRepositoryProvider = Provider<TimetableRepository>(
  (ref) => TimetableRepository(ref.watch(dioProvider)),
);

/// Перегляд розкладу груп і викладачів. Усі маршрути — `@Authorization()`
/// (будь-яка автентифікована роль; редагування бекенд звужує окремо).
class TimetableRepository {
  TimetableRepository(this._dio);

  final Dio _dio;

  /// `GET /schedule/eligible-groups?academicYear` — групи з робочим планом.
  Future<List<TimetableGroup>> groups(String academicYear) =>
      guardApi(() async {
        final res = await _dio.get<List<dynamic>>(
          '/schedule/eligible-groups',
          queryParameters: {'academicYear': academicYear},
        );
        return [
          for (final g in res.data ?? const [])
            TimetableGroup.fromJson(Map<String, dynamic>.from(g as Map)),
        ];
      });

  /// `GET /staff` — усі викладачі (сортування бекенду: прізвище, ім'я).
  Future<List<StaffMember>> staff() => guardApi(() async {
    final res = await _dio.get<List<dynamic>>('/staff');
    return [
      for (final s in res.data ?? const [])
        StaffMember.fromJson(Map<String, dynamic>.from(s as Map)),
    ];
  });

  /// `GET /schedule?groupId&academicYear&semesterNumber` (наскрізний семестр).
  Future<GroupTimetableResult> group({
    required String groupId,
    required String academicYear,
    required int semesterNumber,
  }) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/schedule',
      queryParameters: {
        'groupId': groupId,
        'academicYear': academicYear,
        'semesterNumber': semesterNumber,
      },
    );
    return GroupTimetableResult.fromJson(res.data!);
  });

  /// `GET /schedule/by-teacher/:teacherId?academicYear&semesterNumber` —
  /// бекенд розгортає номер на всі семестри тієї самої половини року
  /// (`concurrentSemesterNumbers`), тож досить передати 1 або 2.
  Future<Timetable> teacher({
    required String teacherId,
    required String academicYear,
    required int term,
  }) => guardApi(() async {
    final res = await _dio.get<List<dynamic>>(
      '/schedule/by-teacher/$teacherId',
      queryParameters: {'academicYear': academicYear, 'semesterNumber': term},
    );
    return Timetable([
      for (final e in res.data ?? const [])
        TimetableEntry.fromJson(Map<String, dynamic>.from(e as Map)),
    ]);
  });
}
