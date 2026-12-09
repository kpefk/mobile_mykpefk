import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/discipline_summary.dart';

final disciplinesRepositoryProvider = Provider<DisciplinesRepository>(
  (ref) => DisciplinesRepository(ref.watch(dioProvider)),
);

/// `@Authorization(...ATTENDANCE_ROLES)` — викладач, завідувач, заступник,
/// директор, адміністратор. Бекенд сам обмежує набір: викладач бачить власні
/// дисципліни й групу, де він куратор; завідувач — групи своїх
/// спеціальностей; заступник/директор/адміністратор — усі.
class DisciplinesRepository {
  DisciplinesRepository(this._dio);

  final Dio _dio;

  /// `GET /attendance/grid/options?academicYear` — пари «група × дисципліна»
  /// із заняттями в журналі.
  Future<List<JournalOption>> options(String academicYear) =>
      guardApi(() async {
        final res = await _dio.get<List<dynamic>>(
          '/attendance/grid/options',
          queryParameters: {'academicYear': academicYear},
        );
        return [
          for (final o in res.data ?? const [])
            JournalOption.fromJson(Map<String, dynamic>.from(o as Map)),
        ];
      });

  /// `GET /attendance/summary?componentTermId&groupId&academicYear&semesterNumber`.
  Future<DisciplineSummary> summary({
    required String componentTermId,
    required String groupId,
    required String academicYear,
    required int semesterNumber,
  }) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/attendance/summary',
      queryParameters: {
        'componentTermId': componentTermId,
        'groupId': groupId,
        'academicYear': academicYear,
        'semesterNumber': semesterNumber,
      },
    );
    return DisciplineSummary.fromJson(res.data!);
  });
}
