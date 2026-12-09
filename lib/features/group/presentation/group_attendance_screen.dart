import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/academic_calendar.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/list_item_grade.dart';
import '../../../core/widgets/progress_row.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../application/group_providers.dart';
import '../domain/group.dart';

/// Відвідуваність групи куратора з початку навчального року: загальна,
/// за дисциплінами (`AttendanceRow`) і студенти в зоні ризику. Маршрут
/// push-сповіщення `/group/attendance`. Окремого макета немає.
class GroupAttendanceScreen extends ConsumerWidget {
  const GroupAttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(currentGroupProvider);
    final g = current.value;

    return Scaffold(
      appBar: TopBar(
        title: 'Відвідуваність групи',
        subtitle: g == null ? null : 'Група ${g.name}',
        onBack: () => backOrGo(context, Routes.group),
      ),
      body: current.when(
        loading: () => const LoadingView(),
        error: (e, _) => Center(
          child: MessageView.error(
            e,
            onRetry: () => ref.invalidate(myGroupsProvider),
          ),
        ),
        data: (g) => g == null
            ? const Center(
                child: MessageView(
                  icon: LucideIcons.users,
                  title: 'Ви не куратор групи',
                ),
              )
            : _GroupAttendanceBody(group: g),
      ),
    );
  }
}

class _GroupAttendanceBody extends ConsumerWidget {
  const _GroupAttendanceBody({required this.group});

  final MyGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendance = ref.watch(groupAttendanceProvider(group.id));
    final students = ref.watch(groupStudentsProvider(group.id)).value;

    return RefreshIndicator(
      onRefresh: () => ref.refresh(groupAttendanceProvider(group.id).future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.s2,
          AppSpace.screen,
          AppSpace.s6,
        ),
        children: attendance.when(
          skipLoadingOnRefresh: true,
          loading: () => const [LoadingView()],
          error: (e, _) => [
            MessageView.error(
              e,
              onRetry: () => ref.invalidate(groupAttendanceProvider(group.id)),
            ),
          ],
          data: (a) => [
            GroupAttendanceSections(
              attendance: a,
              names: {for (final s in students ?? const []) s.id: s.fullName},
            ),
          ],
        ),
      ),
    );
  }
}

/// Секції відвідуваності групи: загальна, студенти з ризиком, за
/// дисциплінами. Спільні для «Моєї групи» куратора й картки групи
/// (адміністрація).
class GroupAttendanceSections extends StatelessWidget {
  const GroupAttendanceSections({
    super.key,
    required this.attendance,
    required this.names,
  });

  final GroupAttendance attendance;

  /// studentId → ПІБ.
  final Map<String, String> names;

  @override
  Widget build(BuildContext context) {
    final a = attendance;
    final risk = [
      for (final e in a.students.entries)
        if (e.value.atRisk) e,
    ]..sort((x, y) => x.value.rate!.compareTo(y.value.rate!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatCardRow(
          left: StatCard(
            label: 'Відвідуваність',
            value: a.totals.percent == null ? '—' : '${a.totals.percent}%',
            hint: pluralCount(
              a.totals.absent,
              'пропуск',
              'пропуски',
              'пропусків',
            ),
            tone: a.totals.atRisk ? StatCardTone.warning : StatCardTone.normal,
          ),
          right: StatCard(
            label: 'Занять',
            value: '${a.sessions}',
            hint: '${AcademicCalendar.displayYear(a.academicYear)} н. р.',
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        SectionHeader(
          title: 'Студенти з ризиком',
          description: 'Відвідуваність нижче 75%',
        ),
        const SizedBox(height: AppSpace.s3),
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s4,
            vertical: AppSpace.s1,
          ),
          child: risk.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpace.s3),
                  child: Text('Таких студентів немає.'),
                )
              : Column(
                  children: [
                    for (var i = 0; i < risk.length; i++)
                      GradeListItem(
                        title: names[risk[i].key] ?? 'Студент',
                        meta: 'Пропусків: ${risk[i].value.absent}',
                        value: '${risk[i].value.percent}%',
                        divider: i < risk.length - 1,
                      ),
                  ],
                ),
        ),
        const SizedBox(height: AppSpace.s6),
        const SectionHeader(title: 'За дисциплінами'),
        const SizedBox(height: AppSpace.s3),
        AppCard(
          child: a.subjects.isEmpty
              ? const Text('Відміток ще немає.')
              : Column(
                  spacing: AppSpace.s4,
                  children: [
                    for (final s in a.subjects)
                      if (s.counts.percent != null)
                        ProgressRow(
                          label: s.subjectName,
                          percent: s.counts.percent!,
                          warning: s.counts.atRisk,
                        ),
                  ],
                ),
        ),
      ],
    );
  }
}
