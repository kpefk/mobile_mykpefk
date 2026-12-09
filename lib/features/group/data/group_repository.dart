import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/group.dart';

final groupRepositoryProvider = Provider<GroupRepository>(
  (ref) => GroupRepository(ref.watch(dioProvider)),
);

/// `/group-leader/*` — групи куратора (і завідувача відділення).
class GroupRepository {
  GroupRepository(this._dio);

  final Dio _dio;

  /// `GET /group-leader/my-groups` — `[]`, якщо користувач не куратор.
  Future<List<MyGroup>> myGroups() => guardApi(() async {
    final res = await _dio.get<List<dynamic>>('/group-leader/my-groups');
    return [
      for (final g in res.data ?? const [])
        MyGroup.fromJson(Map<String, dynamic>.from(g as Map)),
    ];
  });

  /// `GET /group-leader/:groupId/students` (бекенд пише аудит перегляду
  /// контактів батьків — один запис на запит).
  Future<List<GroupStudent>> students(String groupId) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/group-leader/$groupId/students',
    );
    return [
      for (final s in (res.data?['students'] as List? ?? const []))
        GroupStudent.fromJson(Map<String, dynamic>.from(s as Map)),
    ];
  });

  /// `GET /group-leader/:groupId/attendance` — з початку навчального року.
  Future<GroupAttendance> attendance(String groupId) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/group-leader/$groupId/attendance',
    );
    return GroupAttendance.fromJson(res.data!);
  });
}
