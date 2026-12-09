import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/academic_calendar.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/plural.dart';
import '../../../core/utils/vocative.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/list_item_grade.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/progress_row.dart';
import '../../../core/widgets/quick_link.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../attendance/domain/attendance_summary.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../grades/application/journal_providers.dart';
import '../../grades/domain/my_journal.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/domain/profile.dart';
import '../../schedule/application/schedule_providers.dart';
import '../../schedule/data/schedule_repository.dart';
import '../../schedule/presentation/schedule_lesson_card.dart';
import '../../schedule/presentation/schedule_screen.dart' show canOpenJournal;
import '../../settings/presentation/coming_soon_screen.dart';
import '../../notifications/application/notifications_providers.dart';
import '../../surveys/application/surveys_providers.dart';
import '../../admin/presentation/admin_home_screen.dart';
import 'home_change_banner.dart';
import 'office_home_screen.dart';
import 'teacher_home_screen.dart';

/// «Main / Головна»: привітання, наступна пара, показники, останні оцінки,
/// відвідуваність і швидкі переходи. Кожна секція завантажується окремо,
/// тож помилка одного запиту не ховає решту.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final now = ref.watch(clockProvider)();
    final user = ref.watch(sessionProvider).value;
    final profile = ref.watch(profileProvider).value;
    final isStudent = user?.role == UserRole.student;
    final firstName = profile?.firstName ?? _firstNameOf(user?.fullName);
    if (user?.role == UserRole.teacher) return const TeacherHomeScreen();
    if (user?.role == UserRole.administrator) return const AdminHomeScreen();
    if (user != null &&
        (user.role.isManagement ||
            user.role == UserRole.scheduleDispatcher)) {
      return const OfficeHomeScreen();
    }

    Future<void> refresh() async {
      ref.invalidate(unreadCountProvider);
      final futures = <Future<Object?>>[
        ref.refresh(profileProvider.future),
        ref.refresh(upcomingScheduleProvider.future),
        if (isStudent) ...[
          ref.refresh(myJournalProvider.future),
          ref.refresh(pendingSurveysProvider.future),
        ],
      ];
      // Помилки показують самі секції.
      await Future.wait(futures.map((f) => f.catchError((_) => null)));
    }

    return Scaffold(
      appBar: MainAppBar(
        title: firstName == null
            ? 'Вітаємо!'
            : 'Вітаємо, ${vocativeName(firstName)}!',
        subtitle: AppDateFormat.weekdayDayMonth(now),
        action: AppBarAction(
          icon: LucideIcons.bell,
          tooltip: 'Сповіщення',
          badge: ref.watch(unreadCountProvider).value,
          onPressed: () => context.push(Routes.notifications),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: [
            Text(
              _studyLine(user, profile, now),
              style: AppText.body.copyWith(color: c.mutedForeground),
            ),
            const HomeChangeBanner(),
            const SizedBox(height: AppSpace.s6),
            const NextLessonSection(),
            const SizedBox(height: AppSpace.s6),
            if (isStudent) ...[
              const _JournalSections(),
            ] else ...[
              const AppAlert(
                message:
                    'Головна для вашої ролі з\'явиться в наступних '
                    'версіях. Розклад і профіль уже доступні.',
              ),
              const SizedBox(height: AppSpace.s6),
            ],
            const SectionHeader(title: 'Швидкі переходи'),
            const SizedBox(height: AppSpace.s3),
            _QuickLinks(isStudent: isStudent),
          ],
        ),
      ),
    );
  }

  static String? firstNameOf(String? fullName) => _firstNameOf(fullName);

  static String? _firstNameOf(String? fullName) {
    if (fullName == null) return null;
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.length >= 2 ? parts[1] : parts.first;
  }

  /// `Група КН-21 · 2 курс · Інженерія ПЗ · 2026–2027 н. р., 1 семестр`.
  static String _studyLine(AppUser? user, Profile? profile, DateTime now) {
    final s = profile?.student;
    final group = s?.groupName ?? user?.groupName;
    final year = AcademicCalendar.displayYear(
      AcademicCalendar.academicYearOf(now),
    );
    return [
      if (group != null) 'Група $group',
      ?s?.courseName,
      ?s?.studyProgramName,
      '$year н. р., ${AcademicCalendar.termOf(now)} семестр',
    ].join(' · ');
  }
}

/// «Наступна пара» (головні студента й викладача). Викладачеві в картці
/// показується група, а натискання відкриває журнал заняття.
class NextLessonSection extends ConsumerWidget {
  const NextLessonSection({super.key, this.teacher = false});

  final bool teacher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final upcoming = ref.watch(upcomingScheduleProvider);
    final next = upcoming.value?.nextLesson(now);

    String? when;
    if (next != null && !next.date.isSameDay(now)) {
      when = next.date.isSameDay(now.addDays(1))
          ? 'Завтра'
          : _capitalize(AppDateFormat.shortWeekdayDayMonth(next.date));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        SectionHeader(
          title: 'Наступна пара',
          description: when,
          link: 'Розклад',
          onLink: () => context.go(Routes.schedule),
        ),
        upcoming.when(
          skipLoadingOnRefresh: true,
          loading: () =>
              const LoadingView(padding: EdgeInsets.all(AppSpace.s4)),
          error: (e, _) => e is ScheduleUnavailableException
              ? AppAlert(message: e.message)
              : MessageView.error(
                  e,
                  onRetry: () => ref.invalidate(upcomingScheduleProvider),
                ),
          data: (_) => next == null
              ? const AppCard(
                  child: MessageView(
                    icon: LucideIcons.calendarX,
                    title: 'Пар немає',
                    message: 'Найближчого тижня занять не заплановано.',
                  ),
                )
              : ScheduleLessonCard(
                  lesson: next,
                  now: now,
                  showTeacher: !teacher,
                  onTap: teacher && canOpenJournal(next, now)
                      ? () => context.go(
                          Routes.journalLesson(next.entryId, next.date),
                        )
                      : null,
                ),
        ),
      ],
    );
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// Показники, «Останні оцінки» й «Відвідуваність» — з одного запиту
/// `GET /attendance/my-journal`.
class _JournalSections extends ConsumerWidget {
  const _JournalSections();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final journal = ref.watch(myJournalProvider);
    final term = ref.watch(currentTermProvider);
    final year = ref.watch(currentAcademicYearProvider);
    final surveys = ref.watch(pendingSurveysProvider);

    return journal.when(
      skipLoadingOnRefresh: true,
      loading: () => const Padding(
        padding: EdgeInsets.only(bottom: AppSpace.s6),
        child: LoadingView(),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s6),
        child: MessageView.error(
          e,
          onRetry: () => ref.invalidate(myJournalProvider),
        ),
      ),
      data: (j) {
        final avg = GradeAverage.of(j.disciplines);
        final attendance = AttendanceSummary.of(j.forTerm(term));
        final recent = _recentGrades(j.disciplines);
        final graded = j.disciplines.where((d) => d.hasFinal).length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StatCardRow(
              left: StatCard(
                label: 'Середній бал',
                value: avg == null ? '—' : formatAverage(avg.value),
                hint: avg == null
                    ? 'Підсумків ще немає'
                    : '${pluralCount(avg.count, 'підсумок', 'підсумки', 'підсумків')} за рік',
              ),
              right: StatCard(
                label: 'Оцінено дисциплін',
                value: '$graded',
                hint: 'З ${j.disciplines.length} за рік',
              ),
            ),
            const SizedBox(height: AppSpace.s3),
            StatCardRow(
              left: StatCard(
                label: 'Відвідуваність',
                value: attendance.percent == null
                    ? '—'
                    : '${attendance.percent}%',
                hint:
                    '${pluralCount(attendance.missed, 'пропуск', 'пропуски', 'пропусків')} у семестрі',
                tone: attendance.atRisk
                    ? StatCardTone.warning
                    : StatCardTone.normal,
              ),
              right: StatCard(
                label: 'Опитувань пройти',
                value: switch (surveys) {
                  AsyncData(:final value) => '$value',
                  AsyncError() => '—',
                  _ => '…',
                },
                hint: surveys.hasError
                    ? 'Не вдалося завантажити'
                    : 'Чекають на вашу відповідь',
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            SectionHeader(
              title: 'Останні оцінки',
              description:
                  'Навчальний рік ${AcademicCalendar.displayYear(year)}',
              link: 'Усі оцінки',
              onLink: () => context.go(Routes.grades),
            ),
            const SizedBox(height: AppSpace.s3),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s4,
                vertical: AppSpace.s2,
              ),
              child: recent.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpace.s3,
                      ),
                      child: Text(
                        'Підсумкових оцінок цього року ще немає.',
                        style: AppText.body.copyWith(color: c.mutedForeground),
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < recent.length; i++)
                          GradeListItem(
                            title: recent[i].subjectName,
                            meta: [
                              '${recent[i].term} семестр',
                              ?recent[i].controlForm?.label,
                            ].join(' · '),
                            value: recent[i].displayValue,
                            divider: i < recent.length - 1,
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: AppSpace.s6),
            SectionHeader(
              title: 'Відвідуваність',
              description: '$term семестр',
              link: 'Детальніше',
              onLink: () => context.push(Routes.attendance),
            ),
            const SizedBox(height: AppSpace.s3),
            AppCard(
              child: attendance.disciplines.isEmpty
                  ? Text(
                      'Відміток у цьому семестрі ще немає.',
                      style: AppText.body.copyWith(color: c.mutedForeground),
                    )
                  : Column(
                      spacing: AppSpace.s4,
                      children: [
                        for (final d in attendance.disciplines.take(3))
                          ProgressRow(
                            label: d.subjectName,
                            percent: d.percent,
                            warning: d.atRisk,
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: AppSpace.s6),
          ],
        );
      },
    );
  }

  /// Чотири останні підсумки: спершу з новішою датою відомості.
  static List<JournalDiscipline> _recentGrades(List<JournalDiscipline> all) {
    final graded = all.where((d) => d.hasFinal).toList()
      ..sort((a, b) {
        final da = a.lastResultDate;
        final db = b.lastResultDate;
        if (da != null && db != null) return db.compareTo(da);
        if (da != null) return -1;
        if (db != null) return 1;
        return b.semesterNumber.compareTo(a.semesterNumber);
      });
    return graded.take(4).toList();
  }
}

class _QuickLinks extends StatelessWidget {
  const _QuickLinks({required this.isStudent});

  final bool isStudent;

  @override
  Widget build(BuildContext context) {
    final links = <Widget>[
      QuickLink(
        icon: LucideIcons.calendar,
        label: 'Розклад занять',
        onTap: () => context.go(Routes.schedule),
      ),
      if (isStudent) ...[
        QuickLink(
          icon: LucideIcons.graduationCap,
          label: 'Успішність',
          onTap: () => context.go(Routes.grades),
        ),
        QuickLink(
          icon: LucideIcons.userCheck,
          label: 'Відвідуваність',
          onTap: () => context.push(Routes.attendance),
        ),
        QuickLink(
          icon: LucideIcons.bookMarked,
          label: 'Вибіркові дисципліни',
          onTap: () => context.push(Routes.electives),
        ),
        QuickLink(
          icon: LucideIcons.messageSquareText,
          label: 'Опитування',
          onTap: () => context.push(Routes.surveys),
        ),
        QuickLink(
          icon: LucideIcons.clipboardList,
          label: 'Завдання',
          // Google Classroom: бекенд відкриває `/google-classroom/*` лише
          // викладачам і адміністрації (ATTENDANCE_ROLES).
          onTap: () => showUnavailable(
            context,
            'Завдання поки що переглядайте в Google Classroom — у застосунку '
            'їх буде додано пізніше.',
          ),
        ),
      ] else
        QuickLink(
          icon: LucideIcons.user,
          label: 'Профіль',
          onTap: () => context.go(Routes.profile),
        ),
    ];

    return Column(
      spacing: AppSpace.s3,
      children: [
        for (var i = 0; i < links.length; i += 2)
          Row(
            spacing: AppSpace.s3,
            children: [
              Expanded(child: links[i]),
              Expanded(
                child: i + 1 < links.length
                    ? links[i + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
      ],
    );
  }
}
