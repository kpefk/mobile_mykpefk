import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/student_record.dart';

final studentsRepositoryProvider = Provider<StudentsRepository>(
  (ref) => StudentsRepository(ref.watch(dioProvider)),
);

/// `GET /students` — `@Authorization(HEAD_OF_DEPARTMENT, DEPUTY_DIRECTOR,
/// DIRECTOR, ADMINISTRATOR)`. Картку (`GET /students/:id`) не викликаємо:
/// вона повертає повний запис з ПДн, а застосунку досить полів списку.
class StudentsRepository {
  StudentsRepository(this._dio);

  final Dio _dio;

  /// Усі студенти (за ПІБ), без пагінації; фільтрація — на клієнті.
  Future<List<StudentRecord>> all() => guardApi(() async {
    final res = await _dio.get<List<dynamic>>(
      '/students',
      queryParameters: {'status': 'all'},
    );
    return [
      for (final s in res.data ?? const [])
        StudentRecord.fromJson(Map<String, dynamic>.from(s as Map)),
    ];
  });
}
