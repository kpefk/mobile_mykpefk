import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../group/application/group_providers.dart';
import '../data/groups_repository.dart';
import '../domain/college_group.dart';

final allGroupsProvider = FutureProvider<List<CollegeGroup>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(groupsRepositoryProvider).all();
}, retry: (_, _) => null);

final groupDetailsProvider = FutureProvider.family<CollegeGroup, String>((
  ref,
  id,
) {
  ref.watch(currentUserIdProvider);
  return ref.watch(groupsRepositoryProvider).byId(id);
}, retry: (_, _) => null);

/// Чи може поточний користувач бачити відвідуваність групи
/// (`GroupLeaderGuard`): заступник, директор, адміністратор — будь-яку;
/// завідувач відділення й куратор — лише свої (`/group-leader/my-groups`).
final canViewGroupAttendanceProvider =
    Provider.family<AsyncValue<bool>, String>((ref, groupId) {
      final role = ref.watch(sessionProvider.select((s) => s.value?.role));
      if (role == UserRole.deputyDirector ||
          role == UserRole.director ||
          role == UserRole.administrator) {
        return const AsyncData(true);
      }
      if (role == UserRole.headOfDepartment || role == UserRole.teacher) {
        return ref
            .watch(myGroupsProvider)
            .whenData((groups) => groups.any((g) => g.id == groupId));
      }
      return const AsyncData(false);
    });
