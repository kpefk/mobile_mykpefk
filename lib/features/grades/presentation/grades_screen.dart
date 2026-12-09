import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/academic_calendar.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/list_item_grade.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/segmented_control.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../application/journal_providers.dart';
import '../domain/my_journal.dart';

/// «Main / Успішність»: перемикач семестрів, показники й «Залікова книжка».
class GradesScreen extends ConsumerStatefulWidget {
  const GradesScreen({super.key});

  @override
  ConsumerState<GradesScreen> createState() => _GradesScreenState();
}

class _GradesScreenState extends ConsumerState<GradesScreen> {
  /// 1, 2 або `null` — «Усі».
  late int? _term = ref.read(currentTermProvider);

  @override
  Widget build(BuildContext context) {
    final year = ref.watch(currentAcademicYearProvider);
    final journal = ref.watch(myJournalProvider);

    return Scaffold(
      appBar: MainAppBar(
        title: 'Успішність',
        subtitle: 'Навчальний рік ${AcademicCalendar.displayYear(year)}',
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myJournalProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: [
            AppSegmentedControl<int?>(
              selected: _term,
              onChanged: (t) => setState(() => _term = t),
              segments: const [
                Segment(value: 1, label: '1 семестр'),
                Segment(value: 2, label: '2 семестр'),
                Segment(value: null, label: 'Усі'),
              ],
            ),
            const SizedBox(height: AppSpace.s5),
            ...journal.when(
              skipLoadingOnRefresh: true,
              loading: () => const [LoadingView()],
              error: (e, _) => [
                MessageView.error(
                  e,
                  onRetry: () => ref.invalidate(myJournalProvider),
                ),
              ],
              data: (j) => _content(j.forTerm(_term)),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(List<JournalDiscipline> list) {
    if (list.isEmpty) {
      return const [
        MessageView(
          icon: LucideIcons.graduationCap,
          title: 'Оцінок поки немає',
          message:
              'Дисципліни й оцінки з\'являться, щойно викладачі '
              'заповнять журнал.',
        ),
      ];
    }
    final avg = GradeAverage.of(list);
    final graded = list.where((d) => d.hasFinal).length;
    final period = _term == null ? 'за рік' : 'у семестрі';
    final termLabel = _term == null ? 'Навчальний рік' : '$_term семестр';

    return [
      StatCardRow(
        left: StatCard(
          label: 'Середній бал',
          value: avg == null ? '—' : formatAverage(avg.value),
          hint: avg == null
              ? 'Підсумків ще немає'
              : '${pluralCount(avg.count, 'підсумок', 'підсумки', 'підсумків')} '
                    '$period',
        ),
        right: StatCard(
          label: 'Оцінено дисциплін',
          value: '$graded',
          hint: 'З ${list.length} $period',
        ),
      ),
      const SizedBox(height: AppSpace.s5),
      SectionHeader(
        title: 'Залікова книжка',
        description:
            '$termLabel · '
            '${pluralCount(list.length, 'дисципліна', 'дисципліни', 'дисциплін')}',
      ),
      const SizedBox(height: AppSpace.s3),
      AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s4,
          vertical: AppSpace.s2,
        ),
        child: Column(
          children: [
            for (var i = 0; i < list.length; i++)
              GradeListItem(
                title: list[i].subjectName,
                meta: transcriptMeta(list[i], showTerm: _term == null),
                value: list[i].displayValue,
                divider: i < list.length - 1,
              ),
          ],
        ),
      ),
    ];
  }
}

/// Мета рядка оцінки: `1 семестр · Екзамен · поточна`.
String? transcriptMeta(JournalDiscipline d, {bool showTerm = true}) {
  final parts = [
    if (showTerm) '${d.term} семестр',
    if (d.controlForm != null) d.controlForm!.label,
    if (!d.hasFinal && d.stats.averageGrade != null) 'поточний бал',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}
