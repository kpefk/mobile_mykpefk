import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../data/students_repository.dart';
import '../domain/student_record.dart';

final studentsProvider = FutureProvider<List<StudentRecord>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(studentsRepositoryProvider).all();
}, retry: (_, _) => null);

/// Студент зі списку (картка не робить окремого запиту).
final studentRecordProvider =
    Provider.family<AsyncValue<StudentRecord?>, String>((ref, id) {
      return ref
          .watch(studentsProvider)
          .whenData((all) => all.where((s) => s.id == id).firstOrNull);
    });
