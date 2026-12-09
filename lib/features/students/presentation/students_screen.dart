import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/card_sliver_list.dart';
import '../../../core/widgets/entity_row.dart';
import '../../../core/widgets/filter_chip.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../application/students_providers.dart';
import '../domain/student_record.dart';
import '../domain/students_query.dart';
import 'students_filter_sheet.dart';

/// Вкладка «Студенти» (адміністратор і керівництво): довідник студентів із
/// ЄДЕБО — пошук за ПІБ чи групою, стан навчання (чипи), фільтри за курсом,
/// групою, спеціальністю, формою, рівнем, акаунтом і особливостями
/// (шторка, активні фільтри — чипами з «Скинути все»), сортування; картка
/// лише для перегляду. Фільтри живуть, доки відкрито вкладку.
class StudentsScreen extends ConsumerStatefulWidget {
  const StudentsScreen({super.key});

  @override
  ConsumerState<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends ConsumerState<StudentsScreen> {
  StudentsFilter _status = StudentsFilter.studying;
  StudentFilters _filters = StudentFilters.empty;
  StudentSort _sort = StudentSort.nameAsc;
  String _query = '';

  List<StudentRecord> _visible(
    List<StudentRecord> all,
    DateTime now, {
    StudentFilters? filters,
  }) => queryStudents(
    all.where((s) => _status.matches(s, now)),
    search: _query,
    filters: filters ?? _filters,
    sort: _sort,
  );

  Future<void> _openFilters(List<StudentRecord> all, DateTime now) async {
    final result = await showStudentFilterSheet(
      context,
      students: all,
      initial: _filters,
      countFor: (f) => _visible(all, now, filters: f).length,
    );
    if (result != null && mounted) setState(() => _filters = result);
  }

  Future<void> _openSort() async {
    final result = await showStudentSortSheet(context, _sort);
    if (result != null && mounted) setState(() => _sort = result);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final students = ref.watch(studentsProvider);
    final now = ref.watch(clockProvider)();
    final all = students.value ?? const <StudentRecord>[];
    final visible = _visible(all, now);
    // Лічильники стану — з урахуванням пошуку й фільтрів.
    final base = queryStudents(all, search: _query, filters: _filters);
    final counts = {
      for (final f in StudentsFilter.values)
        f: base.where((s) => f.matches(s, now)).length,
    };
    final studying = all
        .where((s) => StudentsFilter.studying.matches(s, now))
        .length;
    final active = _filters.activeValues;

    return Scaffold(
      appBar: MainAppBar(
        title: 'Студенти',
        subtitle: students.hasValue
            ? '${formatCount(studying)} '
                  '${plural(studying, 'навчається', 'навчаються', 'навчаються')}'
            : null,
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(studentsProvider.future),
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
                    hint: 'ПІБ або група',
                    leadingIcon: LucideIcons.search,
                    textInputAction: TextInputAction.search,
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: AppSpace.s3),
                  Row(
                    spacing: AppSpace.s3,
                    children: [
                      Expanded(
                        child: AppButton(
                          label: active.isEmpty
                              ? 'Фільтри'
                              : 'Фільтри · ${active.length}',
                          variant: AppButtonVariant.outline,
                          leading: const Icon(
                            LucideIcons.slidersHorizontal,
                            size: 20,
                          ),
                          onPressed: students.hasValue
                              ? () => _openFilters(all, now)
                              : null,
                        ),
                      ),
                      Expanded(
                        child: AppButton(
                          label: _sort.shortLabel,
                          variant: AppButtonVariant.outline,
                          leading: const Icon(
                            LucideIcons.arrowUpDown,
                            size: 20,
                          ),
                          onPressed: _openSort,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s3),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      spacing: AppSpace.s2,
                      children: [
                        for (final f in StudentsFilter.values)
                          AppFilterChip(
                            label: f.label,
                            count: students.hasValue ? counts[f] : null,
                            active: f == _status,
                            onTap: () => setState(() => _status = f),
                          ),
                      ],
                    ),
                  ),
                  if (active.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s3),
                    Wrap(
                      spacing: AppSpace.s2,
                      runSpacing: AppSpace.s2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final v in active)
                          _ActiveFilterChip(
                            label: v.value,
                            onRemove: () => setState(
                              () =>
                                  _filters = _filters.toggle(v.field, v.value),
                            ),
                          ),
                        TextButton(
                          onPressed: () =>
                              setState(() => _filters = StudentFilters.empty),
                          child: Text(
                            'Скинути все',
                            style: AppText.bodyMedium.copyWith(
                              color: c.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (students.hasValue &&
                      (active.isNotEmpty || _query.trim().isNotEmpty)) ...[
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      'Знайдено: ${formatCount(visible.length)}',
                      style: AppText.caption.copyWith(color: c.mutedForeground),
                    ),
                  ],
                ],
              ),
            ),
            ...students.when(
              skipLoadingOnRefresh: true,
              loading: () => const [SliverToBoxAdapter(child: LoadingView())],
              error: (e, _) => [
                SliverToBoxAdapter(
                  child: MessageView.error(
                    e,
                    onRetry: () => ref.invalidate(studentsProvider),
                  ),
                ),
              ],
              data: (_) => visible.isEmpty
                  ? [
                      SliverToBoxAdapter(
                        child: MessageView(
                          icon: LucideIcons.userSearch,
                          title: 'Нікого не знайдено',
                          message: _query.isEmpty && active.isEmpty
                              ? 'У цій категорії студентів немає.'
                              : 'Змініть пошук або фільтри.',
                        ),
                      ),
                    ]
                  : [
                      CardSliverList(
                        itemCount: visible.length,
                        itemBuilder: (context, i, divider) {
                          final s = visible[i];
                          final status = s.statusAt(now);
                          return EntityRow(
                            title: s.fullName,
                            avatarName: s.fullName,
                            subtitle: status == StudentStatus.studying
                                ? (s.groupLine.isEmpty ? null : s.groupLine)
                                : status.label,
                            muted: status != StudentStatus.studying,
                            divider: divider,
                            onTap: () => context.push(Routes.student(s.id)),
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

/// Чип активного фільтра з кнопкою «прибрати».
class _ActiveFilterChip extends StatelessWidget {
  const _ActiveFilterChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'Прибрати фільтр $label',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onRemove,
        child: Container(
          padding: const EdgeInsets.fromLTRB(AppSpace.s3, 6, AppSpace.s2, 6),
          decoration: BoxDecoration(
            color: c.primaryLight,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpace.s1,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 240),
                child: Text(
                  label,
                  style: AppText.caption.copyWith(color: c.primary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(LucideIcons.x, size: 14, color: c.primary),
            ],
          ),
        ),
      ),
    );
  }
}
