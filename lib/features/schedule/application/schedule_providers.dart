import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/clock.dart';
import '../../../core/utils/date_format.dart';
import '../../auth/application/session_controller.dart';
import '../data/schedule_repository.dart';
import '../domain/schedule.dart';

/// Розклад тижня (Пн–Нд), ключ — понеділок.
final weekScheduleProvider = FutureProvider.family<MySchedule, DateTime>((
  ref,
  monday,
) {
  ref.watch(currentUserIdProvider);
  return ref.watch(scheduleRepositoryProvider).fetch(monday, monday.addDays(6));
}, retry: (_, _) => null);

/// Найближчі 7 днів від сьогодні — для «Наступна пара» на головній.
final upcomingScheduleProvider = FutureProvider<MySchedule>((ref) {
  ref.watch(currentUserIdProvider);
  final today = ref.watch(clockProvider)().dateOnly;
  return ref.watch(scheduleRepositoryProvider).fetch(today, today.addDays(6));
}, retry: (_, _) => null);

/// Вибрана дата на екрані «Розклад». Типово — сьогодні (у неділю — понеділок).
final selectedScheduleDateProvider =
    NotifierProvider<SelectedDateNotifier, DateTime>(SelectedDateNotifier.new);

class SelectedDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => defaultDate(ref.read(clockProvider)());

  static DateTime defaultDate(DateTime now) {
    final today = now.dateOnly;
    return today.weekday == DateTime.sunday ? today.addDays(1) : today;
  }

  void select(DateTime date) => state = date.dateOnly;

  void today() => state = defaultDate(ref.read(clockProvider)());

  void shiftWeek(int weeks) => state = state.addDays(7 * weeks);
}
