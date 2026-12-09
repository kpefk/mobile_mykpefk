import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../data/group_repository.dart';
import '../domain/group.dart';

final myGroupsProvider = FutureProvider<List<MyGroup>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(groupRepositoryProvider).myGroups();
}, retry: (_, _) => null);

/// Вибрана група (якщо груп кілька). `null` — перша.
final selectedGroupIdProvider =
    NotifierProvider<SelectedGroupNotifier, String?>(SelectedGroupNotifier.new);

class SelectedGroupNotifier extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(currentUserIdProvider);
    return null;
  }

  void select(String id) => state = id;
}

/// Поточна група: вибрана або перша зі списку; `null` — груп немає.
final currentGroupProvider = Provider<AsyncValue<MyGroup?>>((ref) {
  final selected = ref.watch(selectedGroupIdProvider);
  return ref
      .watch(myGroupsProvider)
      .whenData(
        (groups) =>
            groups.where((g) => g.id == selected).firstOrNull ??
            groups.firstOrNull,
      );
});

final groupStudentsProvider = FutureProvider.family<List<GroupStudent>, String>(
  (ref, groupId) {
    ref.watch(currentUserIdProvider);
    return ref.watch(groupRepositoryProvider).students(groupId);
  },
  retry: (_, _) => null,
);

final groupAttendanceProvider = FutureProvider.family<GroupAttendance, String>((
  ref,
  groupId,
) {
  ref.watch(currentUserIdProvider);
  return ref.watch(groupRepositoryProvider).attendance(groupId);
}, retry: (_, _) => null);
