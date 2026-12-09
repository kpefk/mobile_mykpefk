import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/current_term.dart';
import '../../../core/utils/clock.dart';
import '../../auth/application/session_controller.dart';
import '../data/timetable_repository.dart';
import '../domain/timetable.dart';

/// Розклад кого переглядаємо.
enum TimetableMode { group, teacher }

/// Вибір на екрані перегляду розкладу: режим, група або викладач.
class TimetableSelection {
  const TimetableSelection({
    this.mode = TimetableMode.group,
    this.group,
    this.teacher,
  });

  final TimetableMode mode;
  final TimetableGroup? group;
  final StaffMember? teacher;

  bool get hasTarget =>
      mode == TimetableMode.group ? group != null : teacher != null;

  TimetableSelection copyWith({
    TimetableMode? mode,
    TimetableGroup? group,
    StaffMember? teacher,
  }) => TimetableSelection(
    mode: mode ?? this.mode,
    group: group ?? this.group,
    teacher: teacher ?? this.teacher,
  );
}

final timetableSelectionProvider =
    NotifierProvider<TimetableSelectionNotifier, TimetableSelection>(
      TimetableSelectionNotifier.new,
    );

class TimetableSelectionNotifier extends Notifier<TimetableSelection> {
  @override
  TimetableSelection build() {
    ref.watch(currentUserIdProvider);
    return const TimetableSelection();
  }

  void setMode(TimetableMode mode) => state = state.copyWith(mode: mode);

  void pickGroup(TimetableGroup g) =>
      state = state.copyWith(mode: TimetableMode.group, group: g);

  void pickTeacher(StaffMember t) =>
      state = state.copyWith(mode: TimetableMode.teacher, teacher: t);
}

/// День тижня 1…6 (Пн…Сб); неділя → понеділок.
final timetableDayProvider = NotifierProvider<TimetableDayNotifier, int>(
  TimetableDayNotifier.new,
);

class TimetableDayNotifier extends Notifier<int> {
  @override
  int build() {
    final weekday = ref.read(clockProvider)().weekday;
    return weekday == DateTime.sunday ? 1 : weekday;
  }

  void select(int day) => state = day;
}

final timetableGroupsProvider = FutureProvider<List<TimetableGroup>>((ref) {
  ref.watch(currentUserIdProvider);
  final (year, _) = ref.watch(academicNowProvider);
  return ref.watch(timetableRepositoryProvider).groups(year);
}, retry: (_, _) => null);

/// Працюючі викладачі.
final staffProvider = FutureProvider<List<StaffMember>>((ref) async {
  ref.watch(currentUserIdProvider);
  final all = await ref.watch(timetableRepositoryProvider).staff();
  return [
    for (final s in all)
      if (s.isActive) s,
  ];
}, retry: (_, _) => null);

/// Розклад групи на поточний семестр року. Якщо в робочому плані групи
/// немає семестру цієї половини року — `GroupTimetableResult()` без розкладу.
final groupTimetableProvider =
    FutureProvider.family<GroupTimetableResult, TimetableGroup>((ref, g) {
      ref.watch(currentUserIdProvider);
      final (year, term) = ref.watch(academicNowProvider);
      final semester = g.semesterFor(term);
      if (semester == null) return const GroupTimetableResult();
      return ref
          .watch(timetableRepositoryProvider)
          .group(groupId: g.id, academicYear: year, semesterNumber: semester);
    }, retry: (_, _) => null);

final teacherTimetableProvider = FutureProvider.family<Timetable, String>((
  ref,
  teacherId,
) {
  ref.watch(currentUserIdProvider);
  final (year, term) = ref.watch(academicNowProvider);
  return ref
      .watch(timetableRepositoryProvider)
      .teacher(teacherId: teacherId, academicYear: year, term: term);
}, retry: (_, _) => null);
