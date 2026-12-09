import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/application/session_controller.dart';
import '../features/auth/domain/app_user.dart';
import '../features/classrooms/application/classrooms_providers.dart';
import '../features/group/application/group_providers.dart';
import 'navigation.dart';

/// Особистий доступ поточного користувача (як у сайдбарі вебу):
/// картка викладача — з `GET /auth/profile`; «Моя група» —
/// `GET /group-leader/my-groups` (запитується, якщо є картка викладача або
/// роль завідувача); «Мій кабінет» — `GET /classrooms/my` (якщо є картка).
final personalAccessProvider = Provider<PersonalAccess>((ref) {
  final user = ref.watch(sessionProvider.select((s) => s.value));
  if (user == null) return PersonalAccess.none;
  final role = user.role;
  final teacherProfile = user.hasTeacherProfile || role == UserRole.teacher;
  final personal = RoleSets.personalTeacher.contains(role);

  bool? groupLeader = false;
  if (personal && (teacherProfile || role == UserRole.headOfDepartment)) {
    final groups = ref.watch(myGroupsProvider);
    groupLeader = groups.hasValue && !groups.hasError
        ? groups.value!.isNotEmpty
        : null;
  }

  bool? classroomHead = false;
  if (personal && teacherProfile) {
    final room = ref.watch(myClassroomProvider);
    classroomHead = room.hasValue && !room.hasError ? room.value != null : null;
  }

  return PersonalAccess(
    hasTeacherProfile: user.hasTeacherProfile,
    groupLeader: groupLeader,
    classroomHead: classroomHead,
  );
});
