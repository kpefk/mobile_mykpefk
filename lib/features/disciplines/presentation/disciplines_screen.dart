import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/utils/current_term.dart';
import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/academic_calendar.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/card_sliver_list.dart';
import '../../../core/widgets/entity_row.dart';
import '../../../core/widgets/filter_chip.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/domain/app_user.dart';
import '../application/disciplines_providers.dart';
import '../domain/discipline_summary.dart';

/// Дисципліни з журналом (`/disciplines`): для викладача — «Успішність»
/// (власні дисципліни й група куратора), для керівництва — зведена
/// відвідуваність за дисциплінами. Натискання — зведення дисципліни групи.
class DisciplinesScreen extends ConsumerStatefulWidget {
  const DisciplinesScreen({super.key});

  @override
  ConsumerState<DisciplinesScreen> createState() => _DisciplinesScreenState();
}

class _DisciplinesScreenState extends ConsumerState<DisciplinesScreen> {
  late int _term = ref.read(academicNowProvider).$2;
  bool _ownOnly = false;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionProvider.select((s) => s.value));
    // «Лише мої» — і для керівника з карткою викладача.
    final teacher =
        user?.role == UserRole.teacher || (user?.hasTeacherProfile ?? false);
    final (year, _) = ref.watch(academicNowProvider);
    final options = ref.watch(journalOptionsProvider);
    final all = options.value ?? const <JournalOption>[];
    final q = _query.trim().toLowerCase();
    bool inTerm(JournalOption o) =>
        AcademicCalendar.termOfSemester(o.semesterNumber) == _term;
    final visible = [
      for (final o in all)
        if (inTerm(o) &&
            (!_ownOnly || o.isOwn) &&
            (q.isEmpty ||
                o.subjectName.toLowerCase().contains(q) ||
                o.groupName.toLowerCase().contains(q)))
          o,
    ];
    final hasForeign = all.any((o) => !o.isOwn);

    return Scaffold(
      appBar: TopBar(
        // Як пункт сайдбару вебу «Журнал групи» (`/journal`).
        title: 'Журнал групи',
        subtitle:
            '${AcademicCalendar.displayYear(year)} н. р. · за дисциплінами',
        onBack: () => backOrHome(context),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(journalOptionsProvider.future),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.s2,
                AppSpace.screen,
                AppSpace.s4,
              ),
              sliver: SliverList.list(
                children: [
                  AppTextField(
                    label: 'Пошук',
                    hint: 'Дисципліна або група',
                    leadingIcon: LucideIcons.search,
                    textInputAction: TextInputAction.search,
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      spacing: AppSpace.s2,
                      children: [
                        for (final t in const [1, 2])
                          AppFilterChip(
                            label: '$t семестр',
                            count: options.hasValue
                                ? all
                                      .where(
                                        (o) =>
                                            AcademicCalendar.termOfSemester(
                                              o.semesterNumber,
                                            ) ==
                                            t,
                                      )
                                      .length
                                : null,
                            active: _term == t,
                            onTap: () => setState(() => _term = t),
                          ),
                        if (teacher && hasForeign)
                          AppFilterChip(
                            label: 'Лише мої',
                            active: _ownOnly,
                            onTap: () => setState(() => _ownOnly = !_ownOnly),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ...options.when(
              skipLoadingOnRefresh: true,
              loading: () => const [SliverToBoxAdapter(child: LoadingView())],
              error: (e, _) => [
                SliverToBoxAdapter(
                  child: MessageView.error(
                    e,
                    onRetry: () => ref.invalidate(journalOptionsProvider),
                  ),
                ),
              ],
              data: (_) => visible.isEmpty
                  ? [
                      SliverToBoxAdapter(
                        child: MessageView(
                          icon: LucideIcons.bookOpen,
                          title: 'Дисциплін немає',
                          message: all.isEmpty
                              ? 'У журналі цього навчального року ще немає '
                                    'проведених занять.'
                              : 'Змініть семестр або пошуковий запит.',
                        ),
                      ),
                    ]
                  : [
                      CardSliverList(
                        itemCount: visible.length,
                        itemBuilder: (context, i, divider) {
                          final o = visible[i];
                          return EntityRow(
                            title: o.subjectName,
                            icon: LucideIcons.bookOpen,
                            subtitle:
                                'Група ${o.groupName} · '
                                '${pluralCount(o.sessionCount, 'заняття', 'заняття', 'занять')}',
                            divider: divider,
                            onTap: () => context.push(
                              Routes.disciplineSummary(
                                groupId: o.groupId,
                                componentTermId: o.componentTermId,
                                academicYear: o.academicYear,
                                semesterNumber: o.semesterNumber,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}
