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
