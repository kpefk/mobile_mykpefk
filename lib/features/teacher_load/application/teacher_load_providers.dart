import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/current_term.dart';
import '../../auth/application/session_controller.dart';
import '../data/teacher_load_repository.dart';
import '../domain/teacher_load.dart';

/// Навантаження на поточний навчальний рік.
final teacherLoadProvider = FutureProvider<TeacherLoad>((ref) {
  ref.watch(currentUserIdProvider);
  final (year, _) = ref.watch(academicNowProvider);
  return ref.watch(teacherLoadRepositoryProvider).mine(year);
}, retry: (_, _) => null);
