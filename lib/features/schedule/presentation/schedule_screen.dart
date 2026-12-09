import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/day_chip.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../profile/application/profile_providers.dart';
import '../../timetable/presentation/timetable_screen.dart';
import '../application/schedule_providers.dart';
import '../../../core/widgets/change_banner.dart';
import '../domain/schedule.dart';
import '../domain/schedule_changes.dart';
import 'change_details_sheet.dart';
import 'schedule_lesson_card.dart';

/// «Main / Розклад»: місяць і «Сьогодні», стрічка днів Пн–Сб, заголовок
/// дня з кількістю пар і картки занять. Тиждень гортається свайпом по
/// стрічці днів, будь-яка дата — через календар у панелі. Дні зі змінами
/// позначені крапкою, над парами — банер змін, натискання на змінену пару
/// відкриває шторку деталей. `?date=&entry=` (зі сповіщення) відкриває день
/// і деталі заняття.
class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key, this.initialDate, this.focusEntryId});

  final DateTime? initialDate;
  final String? focusEntryId;

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  /// Запит на показ деталей (ключ — дата|entry), щоб відкрити шторку один раз.
  String? _pendingFocus;

  @override
  void initState() {
    super.initState();
    _applyDeepLink();
  }

  @override
  void didUpdateWidget(ScheduleScreen old) {
    super.didUpdateWidget(old);
    if (widget.initialDate != old.initialDate ||
        widget.focusEntryId != old.focusEntryId) {
      _applyDeepLink();
    }
  }

  void _applyDeepLink() {
    final d = widget.initialDate;
    if (d == null) return;
    _pendingFocus = widget.focusEntryId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(selectedScheduleDateProvider.notifier).select(d);
    });
  }

  void _maybeOpenFocused(
    List<ScheduleLesson> lessons,
    bool isTeacher,
    DateTime now,
  ) {
    final id = _pendingFocus;
    if (id == null) return;
    final lesson = lessons.where((l) => l.entryId == id).firstOrNull;
    if (lesson == null) return;
    _pendingFocus = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openDetails(lesson, isTeacher, now);
    });
  }

  void _openDetails(ScheduleLesson l, bool isTeacher, DateTime now) {
    showChangeDetailsSheet(
      context,
      l,
      teacherView: isTeacher,
      onOpenJournal: isTeacher && canOpenJournal(l, now)
          ? () => context.go(Routes.journalLesson(l.entryId, l.date))
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final user = ref.watch(sessionProvider).value;
    if (user != null &&
        user.role != UserRole.student &&
        user.role != UserRole.teacher) {
      // /schedule/me повертає лише власні пари студента чи викладача;
      // адміністрація й диспетчер переглядають розклад груп і викладачів.
      return const TimetableScreen();
    }
    final selected = ref.watch(selectedScheduleDateProvider);
    final monday = selected.mondayOfWeek;
    final week = ref.watch(weekScheduleProvider(monday));
    final now = ref.watch(clockProvider)();
    final notifier = ref.read(selectedScheduleDateProvider.notifier);
    final isTeacher = user?.role == UserRole.teacher;
    final teacherName = isTeacher
        ? ref.watch(profileProvider).value?.teacherShortName
        : null;

    Future<void> pickDate() async {
      final picked = await showDatePicker(
        context: context,
        initialDate: selected,
        firstDate: DateTime(now.year - 1, 9),
        lastDate: DateTime(now.year + 1, 8, 31),
        helpText: 'Оберіть дату',
      );
      if (picked != null) notifier.select(picked);
    }

    final dayLessons = week.value?.lessonsOn(selected);
    final count = dayLessons?.where((l) => l.takesPlace).length;
    final banner = dayLessons == null
        ? null
        : dayChangeBanner(selected, dayLessons, teacher: isTeacher);
    if (dayLessons != null &&
        widget.initialDate != null &&
        selected.isSameDay(widget.initialDate!)) {
      _maybeOpenFocused(dayLessons, isTeacher, now);
    }

    VoidCallback? onLessonTap(ScheduleLesson l) {
      if (l.isChanged || (isTeacher && l.isSubstitute)) {
        return () => _openDetails(l, isTeacher, now);
      }
      if (isTeacher && canOpenJournal(l, now)) {
        return () => context.go(Routes.journalLesson(l.entryId, l.date));
      }
      return null;
    }

    return Scaffold(
      appBar: MainAppBar(
        title: isTeacher ? 'Мій розклад' : 'Розклад',
        subtitle: isTeacher
            ? teacherName
            : user?.groupName == null
            ? null
            : 'Група ${user!.groupName}',
        action: AppBarAction(
          icon: LucideIcons.calendar,
          tooltip: 'Обрати дату',
          onPressed: pickDate,
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(weekScheduleProvider(monday).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppDateFormat.monthYear(selected),
                    style: AppText.h3.copyWith(color: c.foreground),
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: notifier.today,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      'Сьогодні',
                      style: AppText.bodyMedium.copyWith(color: c.primary),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            GestureDetector(
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v.abs() < 200) return;
                notifier.shiftWeek(v < 0 ? 1 : -1);
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 6; i++)
                    _chip(
                      monday.addDays(i),
                      selected,
                      notifier,
                      changeDot: changedLessons(
                        week.value?.lessonsOn(monday.addDays(i)) ?? const [],
                      ).isNotEmpty,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: AppSpace.s2,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      AppDateFormat.weekdayDayMonth(selected),
                      style: AppText.h2.copyWith(color: c.foreground),
                    ),
                  ),
                ),
                if (count != null && count > 0)
                  Text(
                    pluralCount(count, 'пара', 'пари', 'пар'),
                    style: AppText.body.copyWith(color: c.mutedForeground),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            if (banner != null) ...[
              ChangeBanner(
                title: banner.title,
                description: banner.description,
                icon: banner.substitution
                    ? LucideIcons.userPlus
                    : LucideIcons.calendar,
              ),
              const SizedBox(height: AppSpace.s4),
            ],
            ...week.when(
              skipLoadingOnRefresh: true,
              loading: () => const [LoadingView()],
              error: (e, _) => [
                MessageView.error(
                  e,
                  onRetry: () => ref.invalidate(weekScheduleProvider(monday)),
                ),
              ],
              data: (_) => dayLessons == null || dayLessons.isEmpty
                  ? const [
                      MessageView(
                        icon: LucideIcons.calendarX,
                        title: 'Пар немає',
                        message: 'На цей день заняття не заплановані.',
                      ),
                    ]
                  : [
                      for (final l in dayLessons)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpace.s3),
                          child: ScheduleLessonCard(
                            lesson: l,
                            now: now,
                            showTeacher: !isTeacher,
                            onTap: onLessonTap(l),
                          ),
                        ),
                    ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(
    DateTime day,
    DateTime selected,
    SelectedDateNotifier notifier, {
    bool changeDot = false,
  }) {
    return DayChip(
      changeDot: changeDot,
      weekday: AppDateFormat.weekdayShort(day),
      day: '${day.day}',
      active: day.isSameDay(selected),
      semanticLabel: AppDateFormat.weekdayDayMonth(day),
      onTap: () => notifier.select(day),
    );
  }
}

/// Журнал можна відкрити для заняття, що відбулося або йде сьогодні
/// (майбутні дати бекенд відхиляє), і не скасоване.
bool canOpenJournal(ScheduleLesson l, DateTime now) =>
    l.takesPlace && !l.date.isAfter(now.dateOnly);
