import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/entity_row.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/profile_field.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../group/application/group_providers.dart';
import '../../group/presentation/group_attendance_screen.dart';
import '../application/groups_providers.dart';
import '../domain/college_group.dart';

/// Картка групи (`/groups/:id`): дані групи й куратор (`GET /groups/:id`),
/// відвідуваність з початку навчального року
/// (`GET /group-leader/:groupId/attendance` — якщо роль має доступ) і склад.
class GroupCardScreen extends ConsumerWidget {
  const GroupCardScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ref.watch(groupDetailsProvider(groupId));
    final canAttendance =
        ref.watch(canViewGroupAttendanceProvider(groupId)).value ?? false;

    Future<void> refresh() async {
      final futures = <Future<Object?>>[
        ref.refresh(groupDetailsProvider(groupId).future),
        if (canAttendance) ref.refresh(groupAttendanceProvider(groupId).future),
      ];
      // Помилки показують самі секції.
      await Future.wait(futures.map((f) => f.catchError((_) => null)));
    }

    return Scaffold(
      appBar: TopBar(
        title: group.value == null ? 'Група' : 'Група ${group.value!.name}',
        subtitle: group.value?.speciality,
        onBack: () => backOrGo(context, Routes.groups),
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
          children: group.when(
            skipLoadingOnRefresh: true,
            loading: () => const [LoadingView()],
            error: (e, _) => [
              MessageView.error(
                e,
                onRetry: () => ref.invalidate(groupDetailsProvider(groupId)),
              ),
            ],
            data: (g) => [
              _InfoCard(group: g),
              if (canAttendance) ...[
                const SizedBox(height: AppSpace.s6),
                _Attendance(group: g),
              ],
              const SizedBox(height: AppSpace.s6),
              SectionHeader(
                title: 'Склад групи',
                description: pluralCount(
                  g.students.length,
                  'студент',
                  'студенти',
                  'студентів',
                ),
              ),
              const SizedBox(height: AppSpace.s3),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s4,
                  vertical: AppSpace.s1,
                ),
                child: g.students.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpace.s3),
                        child: Text('Студентів у групі немає.'),
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < g.students.length; i++)
                            EntityRow(
                              title: g.students[i].fullName,
                              avatarName: g.students[i].fullName,
                              subtitle: g.students[i].hasAccount
                                  ? null
                                  : 'Без акаунта',
                              divider: i < g.students.length - 1,
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.group});

  final CollegeGroup group;

  @override
  Widget build(BuildContext context) {
    final g = group;
    final fields = <(String, String)>[
      ('Куратор', g.curator?.fullName ?? 'Не призначено'),
      if (g.studyProgram != null) ('Освітня програма', g.studyProgram!),
      if (g.course != null) ('Курс', '${g.course}'),
      if (g.educationForm != null) ('Форма навчання', g.educationForm!),
      ('Зміна', g.shift == 2 ? 'Друга (післяобідня)' : 'Перша (ранкова)'),
      ('Студентів', '${g.studentsCount}'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        if (g.archived)
          const AppAlert(message: 'Група в архіві.')
        else if (g.curator == null)
          const AppAlert(
            message:
                'У групи немає куратора. Призначити його можна у '
                'вебкабінеті.',
          ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              for (final (label, value) in fields)
                ProfileField(label: label, value: value),
            ],
          ),
        ),
      ],
    );
  }
}

class _Attendance extends ConsumerWidget {
  const _Attendance({required this.group});

  final CollegeGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendance = ref.watch(groupAttendanceProvider(group.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          title: 'Відвідуваність',
          description: 'З початку навчального року',
        ),
        const SizedBox(height: AppSpace.s3),
        attendance.when(
          skipLoadingOnRefresh: true,
          loading: () => const LoadingView(),
          error: (e, _) => MessageView.error(
            e,
            onRetry: () => ref.invalidate(groupAttendanceProvider(group.id)),
          ),
          data: (a) => GroupAttendanceSections(
            attendance: a,
            names: {for (final s in group.students) s.id: s.fullName},
          ),
        ),
      ],
    );
  }
}
