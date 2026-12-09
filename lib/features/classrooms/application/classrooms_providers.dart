import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../data/classrooms_repository.dart';
import '../domain/classroom.dart';

final classroomsProvider = FutureProvider<List<Classroom>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(classroomsRepositoryProvider).all();
}, retry: (_, _) => null);

final classroomProvider = FutureProvider.family<Classroom, String>((ref, id) {
  ref.watch(currentUserIdProvider);
  return ref.watch(classroomsRepositoryProvider).byId(id);
}, retry: (_, _) => null);

final myClassroomProvider = FutureProvider<Classroom?>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(classroomsRepositoryProvider).mine();
}, retry: (_, _) => null);

/// Скільки тримати байти фото після того, як їх ніхто не показує.
const classroomPhotoCacheTime = Duration(minutes: 10);

/// Байти фото кабінету за Google Drive `fileId` (`GET /classrooms/photos/:id`).
/// Спільний кеш для мініатюр списку, галереї й повноекранного перегляду:
/// живе [classroomPhotoCacheTime] після останнього слухача; помилка не
/// кешується (наступний показ запитає знову).
final classroomPhotoProvider = FutureProvider.autoDispose
    .family<Uint8List, String>((ref, fileId) async {
      final bytes = await ref.watch(classroomsRepositoryProvider).photo(fileId);
      final link = ref.keepAlive();
      Timer? timer;
      ref
        ..onCancel(() => timer = Timer(classroomPhotoCacheTime, link.close))
        ..onResume(() => timer?.cancel())
        ..onDispose(() => timer?.cancel());
      return bytes;
    }, retry: (_, _) => null);
