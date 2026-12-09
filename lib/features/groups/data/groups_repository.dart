import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/college_group.dart';

final groupsRepositoryProvider = Provider<GroupsRepository>(
  (ref) => GroupsRepository(ref.watch(dioProvider)),
);

/// `GET /groups`, `GET /groups/:id` — `@Authorization()` (будь-яка роль).
class GroupsRepository {
  GroupsRepository(this._dio);

  final Dio _dio;

  /// Усі групи (зокрема архівні), за назвою.
  Future<List<CollegeGroup>> all() => guardApi(() async {
    final res = await _dio.get<List<dynamic>>('/groups');
    return [
      for (final g in res.data ?? const [])
        CollegeGroup.fromJson(Map<String, dynamic>.from(g as Map)),
    ];
  });

  /// Група зі списком студентів (ПІБ; без ПДн).
  Future<CollegeGroup> byId(String id) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/groups/$id');
    return CollegeGroup.fromJson(res.data!);
  });
}
