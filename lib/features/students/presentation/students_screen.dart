import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/card_sliver_list.dart';
import '../../../core/widgets/entity_row.dart';
import '../../../core/widgets/filter_chip.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../application/students_providers.dart';
import '../domain/student_record.dart';

/// Вкладка «Студенти» (адміністратор і керівництво): довідник студентів із
/// ЄДЕБО — пошук за ПІБ чи групою, фільтри, картка лише для перегляду.
class StudentsScreen extends ConsumerStatefulWidget {
  const StudentsScreen({super.key});

  @override
  ConsumerState<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends ConsumerState<StudentsScreen> {
  StudentsFilter _filter = StudentsFilter.studying;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final students = ref.watch(studentsProvider);
    final now = ref.watch(clockProvider)();
    final all = students.value ?? const <StudentRecord>[];
    final q = _query.trim().toLowerCase();
    final visible = [
      for (final s in all)
        if (_filter.matches(s, now) &&
            (q.isEmpty ||
                s.fullName.toLowerCase().contains(q) ||
                (s.groupName?.toLowerCase().contains(q) ?? false)))
          s,
    ];
    final counts = {
      for (final f in StudentsFilter.values)
        f: all.where((s) => f.matches(s, now)).length,
    };
    final studying = counts[StudentsFilter.studying]!;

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
                  const SizedBox(height: AppSpace.s4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      spacing: AppSpace.s2,
                      children: [
                        for (final f in StudentsFilter.values)
                          AppFilterChip(
                            label: f.label,
                            count: students.hasValue ? counts[f] : null,
                            active: f == _filter,
                            onTap: () => setState(() => _filter = f),
                          ),
                      ],
                    ),
                  ),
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
                          message: _query.isEmpty
                              ? 'У цій категорії студентів немає.'
                              : 'Спробуйте інше прізвище або групу.',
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
