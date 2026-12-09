import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/list_item_grade.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/segmented_control.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../application/disciplines_providers.dart';
import '../domain/discipline_summary.dart';

enum _Sort { name, risk }

/// Зведення дисципліни групи за семестр (`/disciplines/summary?group&term&
/// year&semester` → `GET /attendance/summary`): середня відвідуваність і
/// бал, студенти з відсотком присутності, пропусками й середнім балом.
class DisciplineSummaryScreen extends ConsumerStatefulWidget {
  const DisciplineSummaryScreen({super.key, required this.summaryKey});

  final SummaryKey summaryKey;

  @override
  ConsumerState<DisciplineSummaryScreen> createState() =>
      _DisciplineSummaryScreenState();
}

class _DisciplineSummaryScreenState
    extends ConsumerState<DisciplineSummaryScreen> {
  _Sort _sort = _Sort.name;

  @override
  Widget build(BuildContext context) {
    final k = widget.summaryKey;
    final summary = ref.watch(disciplineSummaryProvider(k));
    final option = ref
        .watch(journalOptionsProvider)
        .value
        ?.where(
          (o) =>
              o.groupId == k.groupId &&
              o.componentTermId == k.componentTermId &&
              o.semesterNumber == k.semesterNumber,
        )
        .firstOrNull;

    return Scaffold(
      appBar: TopBar(
        title: summary.value?.subjectName ?? option?.subjectName ?? 'Дисципліна',
        subtitle: [
          if (option != null) 'Група ${option.groupName}',
          '${k.semesterNumber} семестр',
        ].join(' · '),
        onBack: () => backOrGo(context, Routes.disciplines),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(disciplineSummaryProvider(k).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: summary.when(
            skipLoadingOnRefresh: true,
            loading: () => const [LoadingView()],
            error: (e, _) => [
              MessageView.error(
                e,
                onRetry: () => ref.invalidate(disciplineSummaryProvider(k)),
              ),
            ],
            data: (s) => _content(s),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(DisciplineSummary s) {
    final percent = s.averagePercent;
    final grade = s.averageGrade;
    final students = [...s.students]
      ..sort(
        (a, b) => _sort == _Sort.risk
            ? a.percent.compareTo(b.percent)
            : a.fullName.compareTo(b.fullName),
      );
    final risk = s.students.where((x) => x.atRisk).length;

    return [
      StatCardRow(
        left: StatCard(
          label: 'Відвідуваність',
          value: percent == null ? '—' : '$percent%',
          hint: risk == 0 ? 'без ризику' : 'нижче 75%: $risk',
          tone: risk == 0 ? StatCardTone.normal : StatCardTone.warning,
        ),
        right: StatCard(
          label: 'Середній бал',
          value: grade == null ? '—' : grade.toStringAsFixed(1),
          hint: 'занять: ${s.totalLessons}',
        ),
      ),
      const SizedBox(height: AppSpace.s6),
      const SectionHeader(title: 'Студенти'),
      const SizedBox(height: AppSpace.s3),
      AppSegmentedControl<_Sort>(
        segments: const [
          Segment(value: _Sort.name, label: 'За ПІБ'),
          Segment(value: _Sort.risk, label: 'Спершу ризик'),
        ],
        selected: _sort,
        onChanged: (v) => setState(() => _sort = v),
      ),
      const SizedBox(height: AppSpace.s3),
      if (students.isEmpty)
        const MessageView(icon: LucideIcons.users, title: 'Студентів немає')
      else
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s4,
            vertical: AppSpace.s1,
          ),
          child: Column(
            children: [
              for (var i = 0; i < students.length; i++)
                GradeListItem(
                  title: students[i].fullName,
                  meta: _meta(students[i]),
                  value: students[i].totalLessons == 0
                      ? '—'
                      : '${students[i].percent}%',
                  divider: i < students.length - 1,
                ),
            ],
          ),
        ),
    ];
  }

  static String _meta(StudentSummary s) => [
    'Пропусків: ${s.absent + s.excused}'
        '${s.excused > 0 ? ' (н/п ${s.excused})' : ''}',
    if (s.late > 0) 'запізнень: ${s.late}',
    if (s.averageGrade != null) 'бал ${s.averageGrade!.toStringAsFixed(1)}',
  ].join(' · ');
}
