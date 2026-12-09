import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/filter_chip.dart';
import '../../../core/widgets/list_item_grade.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../application/group_providers.dart';
import '../domain/group.dart';

/// «Teacher / Моя група»: показники групи, пошук і список студентів із
/// відвідуваністю. Кілька груп (завідувач) — перемикач `FilterChip`.
class GroupScreen extends ConsumerStatefulWidget {
  const GroupScreen({super.key});

  @override
  ConsumerState<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends ConsumerState<GroupScreen> {
  String _query = '';

  Future<void> _refresh(MyGroup? g) async {
    final futures = <Future<Object?>>[
      ref.refresh(myGroupsProvider.future),
      if (g != null) ...[
        ref.refresh(groupStudentsProvider(g.id).future),
        ref.refresh(groupAttendanceProvider(g.id).future),
      ],
    ];
    await Future.wait(futures.map((f) => f.catchError((_) => null)));
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(myGroupsProvider);
    final current = ref.watch(currentGroupProvider);
    final g = current.value;

    return Scaffold(
      appBar: MainAppBar(
        title: g == null ? 'Моя група' : 'Група ${g.name}',
        subtitle: g == null ? null : groupSubtitle(g),
        action: g == null
            ? null
            : AppBarAction(
                icon: LucideIcons.chartColumn,
                tooltip: 'Відвідуваність групи',
                onPressed: () => context.go(Routes.groupAttendance),
              ),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(g),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: current.when(
            skipLoadingOnRefresh: true,
            loading: () => const [LoadingView()],
            error: (e, _) => [
              MessageView.error(
                e,
                onRetry: () => ref.invalidate(myGroupsProvider),
              ),
            ],
            data: (g) => g == null
                ? const [
                    MessageView(
                      icon: LucideIcons.users,
                      title: 'Ви не куратор групи',
                      message:
                          'Тут з\'явиться ваша група, щойно вас '
                          'призначать куратором.',
                    ),
                  ]
                : [
                    if ((groups.value?.length ?? 0) > 1) ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: AppSpace.s2,
                          children: [
                            for (final x in groups.value!)
                              AppFilterChip(
                                label: x.name,
                                count: x.studentCount,
                                active: x.id == g.id,
                                onTap: () => ref
                                    .read(selectedGroupIdProvider.notifier)
                                    .select(x.id),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.s4),
                    ],
                    ..._groupBody(g),
                  ],
          ),
        ),
      ),
    );
  }

  List<Widget> _groupBody(MyGroup g) {
    final c = context.colors;
    final attendance = ref.watch(groupAttendanceProvider(g.id));
    final students = ref.watch(groupStudentsProvider(g.id));
    final totals = attendance.value?.totals ?? g.attendance;
    final sessions = attendance.value?.sessions ?? g.sessions;

    return [
      StatCardRow(
        left: StatCard(
          label: 'Відвідуваність',
          value: totals?.percent == null ? '—' : '${totals!.percent}%',
          hint: pluralCount(
            totals?.absent ?? 0,
            'пропуск',
            'пропуски',
            'пропусків',
          ),
          tone: totals?.atRisk == true
              ? StatCardTone.warning
              : StatCardTone.normal,
        ),
        right: StatCard(
          label: 'Занять проведено',
          value: '$sessions',
          hint: 'З початку навчального року',
        ),
      ),
      const SizedBox(height: AppSpace.s4),
      AppTextField(
        label: 'Пошук',
        hint: 'ПІБ студента',
        leadingIcon: LucideIcons.search,
        textInputAction: TextInputAction.search,
        onChanged: (v) => setState(() => _query = v),
      ),
      const SizedBox(height: AppSpace.s4),
      ...students.when(
        skipLoadingOnRefresh: true,
        loading: () => const [LoadingView()],
        error: (e, _) => [
          MessageView.error(
            e,
            onRetry: () => ref.invalidate(groupStudentsProvider(g.id)),
          ),
        ],
        data: (list) {
          final rows = GroupStudentRow.build(
            list,
            attendance.value,
            query: _query,
          );
          if (rows.isEmpty) {
            return [
              MessageView(
                icon: LucideIcons.search,
                title: list.isEmpty ? 'Студентів немає' : 'Нікого не знайдено',
                message: list.isEmpty
                    ? 'У групі немає активних студентів.'
                    : 'Спробуйте інше прізвище.',
              ),
            ];
          }
          return [
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s4,
                vertical: AppSpace.s1,
              ),
              child: Column(
                children: [
                  for (var i = 0; i < rows.length; i++)
                    GradeListItem(
                      title: rows[i].student.fullName,
                      meta: studentMeta(rows[i].attendance),
                      value: rows[i].attendance?.percent == null
                          ? '—'
                          : '${rows[i].attendance!.percent}%',
                      divider: i < rows.length - 1,
                    ),
                ],
              ),
            ),
            if (attendance.hasError) ...[
              const SizedBox(height: AppSpace.s3),
              Text(
                'Відвідуваність не завантажилась: '
                '${errorMessageOf(attendance.error!)}',
                style: AppText.caption.copyWith(color: c.destructive),
              ),
            ],
          ];
        },
      ),
    ];
  }
}

/// `Куратор · 2 курс · 24 студенти`.
String groupSubtitle(MyGroup g) => [
  g.access.label,
  ?g.courseName,
  pluralCount(g.studentCount, 'студент', 'студенти', 'студентів'),
].join(' · ');

/// `Пропусків: 3 · ризик` / `Відміток ще немає`.
String studentMeta(AttendanceCounts? a) {
  if (a == null || a.total == 0) return 'Відміток ще немає';
  return [
    'Пропусків: ${a.absent}',
    if (a.late > 0) 'запізнень: ${a.late}',
    if (a.atRisk) 'ризик',
  ].join(' · ');
}
