import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/my_journal.dart';

final journalRepositoryProvider = Provider<JournalRepository>(
  (ref) => JournalRepository(ref.watch(dioProvider)),
);

/// `GET /attendance/my-journal?academicYear=YYYY-YYYY` — лише для ролі
/// STUDENT. (`GET /grades/my-disciplines` у бекенді — маршрут викладача.)
class JournalRepository {
  JournalRepository(this._dio);

  final Dio _dio;

  Future<MyJournal> fetch(String academicYear) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/attendance/my-journal',
      queryParameters: {'academicYear': academicYear},
    );
    return MyJournal.fromJson(res.data!);
  });
}
