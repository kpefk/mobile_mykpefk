import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/teacher_load.dart';

final teacherLoadRepositoryProvider = Provider<TeacherLoadRepository>(
  (ref) => TeacherLoadRepository(ref.watch(dioProvider)),
);

/// `GET /teacher-load/my` — `@Authorization(TEACHER, DEPUTY_DIRECTOR,
/// DIRECTOR, ADMINISTRATOR)`, навантаження поточного користувача-викладача.
class TeacherLoadRepository {
  TeacherLoadRepository(this._dio);

  final Dio _dio;

  Future<TeacherLoad> mine(String academicYear) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/teacher-load/my',
      queryParameters: {'academicYear': academicYear},
    );
    return TeacherLoad.fromJson(res.data!);
  });
}
