import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/classroom.dart';

final classroomsRepositoryProvider = Provider<ClassroomsRepository>(
  (ref) => ClassroomsRepository(ref.watch(dioProvider)),
);

/// Кабінети — читання `@Authorization()` (будь-яка роль); зміни (фото,
/// паспорт) — адміністратор і викладач-завідувач, лише у вебі.
class ClassroomsRepository {
  ClassroomsRepository(this._dio);

  final Dio _dio;

  /// `GET /classrooms` — за номером.
  Future<List<Classroom>> all() => guardApi(() async {
    final res = await _dio.get<List<dynamic>>('/classrooms');
    return [
      for (final c in res.data ?? const [])
        Classroom.fromJson(Map<String, dynamic>.from(c as Map)),
    ];
  });

  /// `GET /classrooms/:id`.
  Future<Classroom> byId(String id) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/classrooms/$id');
    return Classroom.fromJson(res.data!);
  });

  /// `GET /classrooms/photos/:googleFileId` — фото кабінету (проксі Google
  /// Drive). Маршрут `@Public()` (cookie не потрібна), але байти беремо
  /// через той самий `dio`, щоб кешувати їх у провайдері за `fileId` і
  /// підміняти в тестах.
  Future<Uint8List> photo(String googleFileId) => guardApi(() async {
    final res = await _dio.get<List<int>>(
      '/classrooms/photos/${Uri.encodeComponent(googleFileId)}',
      options: Options(
        responseType: ResponseType.bytes,
        headers: {Headers.acceptHeader: 'image/*'},
      ),
    );
    final data = res.data;
    if (data == null || data.isEmpty) {
      throw const ApiException('Фото недоступне.');
    }
    return data is Uint8List ? data : Uint8List.fromList(data);
  });

  /// `GET /classrooms/my` — кабінет, яким завідує користувач-викладач;
  /// `null` (порожнє тіло), якщо такого немає.
  Future<Classroom?> mine() => guardApi(() async {
    final res = await _dio.get<Object?>('/classrooms/my');
    final data = res.data;
    return data is Map
        ? Classroom.fromJson(Map<String, dynamic>.from(data))
        : null;
  });
}
