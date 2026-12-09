import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/plural.dart';
import '../../../core/utils/vocative.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/quick_link.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_card.dart';
import '../../auth/application/session_controller.dart';
import '../../group/application/group_providers.dart';
import '../../group/domain/group.dart';
import '../../journal/application/journal_controller.dart';
import '../../journal/domain/lesson_session.dart';
import '../../profile/application/profile_providers.dart';
import '../../schedule/application/schedule_providers.dart';
import '../../schedule/domain/schedule.dart';
import '../../settings/presentation/coming_soon_screen.dart';
import '../../notifications/application/notifications_providers.dart';
import 'home_change_banner.dart';
import 'home_screen.dart';

/// «Teacher / Головна»: привітання, наступна пара (натискання — журнал),
/// показники дня й групи, швидкі переходи.
class TeacherHomeScreen extends ConsumerWidget {
  const TeacherHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final now = ref.watch(clockProvider)();
    final today = now.dateOnly;
    final user = ref.watch(sessionProvider).value;
    final profile = ref.watch(profileProvider).value;
    final firstName =
        profile?.firstName ?? HomeScreen.firstNameOf(user?.fullName);
    final groups = ref.watch(myGroupsProvider);
    final curated = groups.value
        ?.where((g) => g.access == GroupAccess.curator)
        .firstOrNull;
    final schedule = ref.watch(upcomingScheduleProvider);
    final journal = ref.watch(journalLessonsProvider(today));

    Future<void> refresh() async {
      ref.invalidate(unreadCountProvider);
      final futures = <Future<Object?>>[
        ref.refresh(profileProvider.future),
        ref.refresh(upcomingScheduleProvider.future),
        ref.refresh(myGroupsProvider.future),
        ref.refresh(journalLessonsProvider(today).future),
      ];
      await Future.wait(futures.map((f) => f.catchError((_) => null)));
    }

    final todayLessons = schedule.value
        ?.lessonsOn(today)
        .where((l) => l.takesPlace)
        .toList();
    final substitutions = schedule.value?.days
        .expand((d) => d.lessons)
        .where((l) => l.isSubstitute && l.takesPlace)
        .length;
    final unfilled = journal.value == null
        ? null
        : unfilledJournals(journal.value!, now);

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
              [
                profile?.teacherPosition ?? 'Викладач',
                if (curated != null) 'куратор групи ${curated.name}',
              ].join(' · '),
              style: AppText.body.copyWith(color: c.mutedForeground),
            ),
            const HomeChangeBanner(teacher: true),
            const SizedBox(height: AppSpace.s6),
            const NextLessonSection(teacher: true),
            const SizedBox(height: AppSpace.s6),
            StatCardRow(
              left: StatCard(
                label: 'Пар сьогодні',
                value: todayLessons == null ? '—' : '${todayLessons.length}',
                hint: todayLessons == null
                    ? 'Розклад недоступний'
                    : lessonKindsHint(todayLessons),
              ),
              right: StatCard(
                label: 'Журнали',
                value: unfilled == null ? '—' : '$unfilled',
                hint: 'Не заповнено сьогодні',
                tone: (unfilled ?? 0) > 0
                    ? StatCardTone.warning
                    : StatCardTone.normal,
              ),
            ),
            const SizedBox(height: AppSpace.s3),
            StatCardRow(
              left: StatCard(
                label: 'Моя група',
                value: curated == null ? '—' : '${curated.studentCount}',
                hint: curated == null
                    ? (groups.hasError
                          ? 'Не вдалося завантажити'
                          : 'Ви не куратор')
                    : 'Студенти групи ${curated.name}',
              ),
              right: StatCard(
                label: 'Заміни',
                value: substitutions == null ? '—' : '$substitutions',
                hint: 'На найближчий тиждень',
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            const SectionHeader(title: 'Швидкі переходи'),
            const SizedBox(height: AppSpace.s3),
            _TeacherQuickLinks(),
          ],
        ),
      ),
    );
  }
}

/// Заняття сьогодні, які вже почалися, а сторінки журналу ще немає.
int unfilledJournals(List<LessonSlot> lessons, DateTime now) {
  var n = 0;
  for (final l in lessons) {
    if (l.hasSession) continue;
    final parts = l.startTime.split(':');
    final h = int.tryParse(parts.first);
    final m = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    if (h == null || m == null) continue;
    final start = DateTime(now.year, now.month, now.day, h, m);
    if (!start.isAfter(now)) n++;
  }
  return n;
}

/// Підказка «Пар сьогодні»: `Лабораторна: 2 · Лекція: 2` (макет — «2 лабораторні · 2 лекції»).
String lessonKindsHint(List<ScheduleLesson> lessons) {
  if (lessons.isEmpty) return 'Вихідний від пар';
  final counts = <String, int>{};
  for (final l in lessons) {
    counts[l.kind.label] = (counts[l.kind.label] ?? 0) + 1;
  }
  if (counts.length > 2) {
    return pluralCount(
      counts.length,
      'вид занять',
      'види занять',
      'видів занять',
    );
  }
  return counts.entries.map((e) => '${e.key}: ${e.value}').join(' · ');
}

class _TeacherQuickLinks extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final links = [
      QuickLink(
        icon: LucideIcons.userCheck,
        label: 'Відвідуваність',
        onTap: () => context.go(Routes.journal),
      ),
      QuickLink(
        icon: LucideIcons.graduationCap,
        label: 'Успішність',
        onTap: () => context.push(Routes.disciplines),
      ),
      QuickLink(
        icon: LucideIcons.users,
        label: 'Моя група',
        onTap: () => context.go(Routes.group),
      ),
      QuickLink(
        icon: LucideIcons.doorOpen,
        label: 'Мій кабінет',
        onTap: () => context.push(Routes.myClassroom),
      ),
      QuickLink(
        icon: LucideIcons.chartColumn,
        label: 'Навантаження',
        onTap: () => context.push(Routes.teacherLoad),
      ),
      QuickLink(
        icon: LucideIcons.messageSquareText,
        label: 'Опитування',
        // Бекенд відкриває `/surveys/my` лише студентам.
        onTap: () => showUnavailable(
          context,
          'Опитування в застосунку поки доступні лише студентам.',
        ),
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
              Expanded(child: links[i + 1]),
            ],
          ),
      ],
    );
  }
}
