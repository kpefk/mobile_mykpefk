import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/utils/current_term.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/academic_calendar.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/day_chip.dart';
import '../../../core/widgets/list_item_nav.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/search_picker_sheet.dart';
import '../../../core/widgets/segmented_control.dart';
import '../../../core/widgets/state_views.dart';
import '../application/timetable_providers.dart';
import '../domain/timetable.dart';
import 'timetable_entry_card.dart';

const _weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб'];
const _weekdayNames = [
  'Понеділок',
  'Вівторок',
  'Середа',
  'Четвер',
  'Пʼятниця',
  'Субота',
];

/// Розклад для адміністрації й диспетчера (вкладка «Розклад»): тижневий
/// розклад групи або викладача на поточний семестр — лише перегляд
/// (`/schedule`, `/schedule/by-teacher/:id`). Складання й заміни — у вебі.
class TimetableScreen extends ConsumerWidget {
  const TimetableScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sel = ref.watch(timetableSelectionProvider);
    final notifier = ref.read(timetableSelectionProvider.notifier);
    final (year, term) = ref.watch(academicNowProvider);

    AsyncValue<GroupTimetableResult>? groupResult;
    AsyncValue<Timetable>? teacherResult;
    if (sel.mode == TimetableMode.group && sel.group != null) {
      groupResult = ref.watch(groupTimetableProvider(sel.group!));
    } else if (sel.mode == TimetableMode.teacher && sel.teacher != null) {
      teacherResult = ref.watch(teacherTimetableProvider(sel.teacher!.id));
    }

    Future<void> refresh() async {
      if (sel.mode == TimetableMode.group && sel.group != null) {
        await ref
            .refresh(groupTimetableProvider(sel.group!).future)
            .catchError((_) => const GroupTimetableResult());
      } else if (sel.mode == TimetableMode.teacher && sel.teacher != null) {
        await ref
            .refresh(teacherTimetableProvider(sel.teacher!.id).future)
            .catchError((_) => Timetable(const []));
      }
    }

    return Scaffold(
      appBar: MainAppBar(
        title: 'Розклад',
        subtitle: '${AcademicCalendar.displayYear(year)} н. р., $term семестр',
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
            AppSegmentedControl<TimetableMode>(
              segments: const [
                Segment(
                  value: TimetableMode.group,
                  label: 'Група',
                  icon: LucideIcons.users,
                ),
                Segment(
                  value: TimetableMode.teacher,
                  label: 'Викладач',
                  icon: LucideIcons.user,
                ),
              ],
              selected: sel.mode,
              onChanged: notifier.setMode,
            ),
            const SizedBox(height: AppSpace.s3),
            _TargetPicker(selection: sel),
            const SizedBox(height: AppSpace.s4),
            if (!sel.hasTarget)
              MessageView(
                icon: sel.mode == TimetableMode.group
                    ? LucideIcons.users
                    : LucideIcons.user,
                title: sel.mode == TimetableMode.group
                    ? 'Оберіть групу'
                    : 'Оберіть викладача',
                message: 'Розклад показується на поточний семестр.',
              )
            else if (groupResult != null)
              ...groupResult.when(
                skipLoadingOnRefresh: true,
                loading: () => const [LoadingView()],
                error: (e, _) => [
                  MessageView.error(
                    e,
                    onRetry: () =>
                        ref.invalidate(groupTimetableProvider(sel.group!)),
                  ),
                ],
                data: (r) => r.timetable == null
                    ? [
                        MessageView(
                          icon: LucideIcons.calendarX,
                          title: 'Розклад ще не складено',
                          message: r.warnings.isNotEmpty
                              ? r.warnings.first
                              : 'Для групи ${sel.group!.name} на цей семестр '
                                    'розкладу немає.',
                        ),
                      ]
                    : [_Week(timetable: r.timetable!)],
              )
            else if (teacherResult != null)
              ...teacherResult.when(
                skipLoadingOnRefresh: true,
                loading: () => const [LoadingView()],
                error: (e, _) => [
                  MessageView.error(
                    e,
                    onRetry: () => ref.invalidate(
                      teacherTimetableProvider(sel.teacher!.id),
                    ),
                  ),
                ],
                data: (t) => [_Week(timetable: t, teacherView: true)],
              ),
          ],
        ),
      ),
    );
  }
}

/// Поле вибору групи або викладача (шторка з пошуком).
class _TargetPicker extends ConsumerWidget {
  const _TargetPicker({required this.selection});

  final TimetableSelection selection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGroup = selection.mode == TimetableMode.group;
    final source = isGroup
        ? ref.watch(timetableGroupsProvider)
        : ref.watch(staffProvider);
    final notifier = ref.read(timetableSelectionProvider.notifier);

    Future<void> open() async {
      if (isGroup) {
        final groups = ref.read(timetableGroupsProvider).value;
        if (groups == null) return;
        final picked = await showSearchPicker<TimetableGroup>(
          context,
          title: 'Група',
          searchHint: 'Назва групи',
          selected: selection.group,
          options: [
            for (final g in groups)
              PickerOption(
                value: g,
                title: g.name,
                subtitle: g.course == null ? null : '${g.course} курс',
              ),
          ],
        );
        if (picked != null) notifier.pickGroup(picked);
      } else {
        final staff = ref.read(staffProvider).value;
        if (staff == null) return;
        final picked = await showSearchPicker<StaffMember>(
          context,
          title: 'Викладач',
          searchHint: 'Прізвище',
          selected: selection.teacher,
          options: [
            for (final s in staff)
              PickerOption(value: s, title: s.fullName, subtitle: s.position),
          ],
        );
        if (picked != null) notifier.pickTeacher(picked);
      }
    }

    final chosen = isGroup
        ? selection.group?.name
        : selection.teacher?.fullName;
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s1,
      ),
      child: source.when(
        loading: () => const LoadingView(padding: EdgeInsets.all(AppSpace.s3)),
        error: (e, _) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
          child: AppAlert(message: errorMessageOf(e), tone: AppAlertTone.error),
        ),
        data: (_) => NavListItem(
          icon: isGroup ? LucideIcons.users : LucideIcons.user,
          label: chosen ?? (isGroup ? 'Оберіть групу' : 'Оберіть викладача'),
          value: chosen == null ? null : 'Змінити',
          onTap: open,
        ),
      ),
    );
  }
}

/// Стрічка днів Пн–Пт(Сб) із кількістю пар і заняття вибраного дня.
class _Week extends ConsumerWidget {
  const _Week({required this.timetable, this.teacherView = false});

  final Timetable timetable;
  final bool teacherView;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final day = ref.watch(timetableDayProvider);
    final days = timetable.hasSaturday ? 6 : 5;
    final shown = day > days ? 1 : day;
    final entries = timetable.on(shown);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (timetable.isDraft) ...[
          const AppAlert(
            message: 'Розклад ще не опубліковано — це чернетка диспетчера.',
          ),
          const SizedBox(height: AppSpace.s4),
        ],
        Row(
          mainAxisAlignment: days == 6
              ? MainAxisAlignment.spaceBetween
              : MainAxisAlignment.spaceEvenly,
          children: [
            for (var d = 1; d <= days; d++)
              Builder(
                builder: (context) {
                  final n = timetable.on(d).length;
                  return DayChip(
                    weekday: _weekdays[d - 1],
                    day: n == 0 ? '–' : '$n',
                    active: d == shown,
                    semanticLabel:
                        '${_weekdayNames[d - 1]}, '
                        '${pluralCount(n, 'заняття', 'заняття', 'занять')}',
                    onTap: () =>
                        ref.read(timetableDayProvider.notifier).select(d),
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: AppSpace.s2,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  _weekdayNames[shown - 1],
                  style: AppText.h2.copyWith(color: c.foreground),
                ),
              ),
            ),
            if (entries.isNotEmpty)
              Text(
                pluralCount(entries.length, 'заняття', 'заняття', 'занять'),
                style: AppText.body.copyWith(color: c.mutedForeground),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        if (entries.isEmpty)
          const MessageView(
            icon: LucideIcons.calendarX,
            title: 'Занять немає',
            message: 'Цього дня пар за розкладом немає.',
          )
        else
          Column(
            spacing: AppSpace.s3,
            children: [
              for (final e in entries)
                TimetableEntryCard(
                  entry: e,
                  shift: timetable.shift,
                  showGroup: teacherView,
                ),
            ],
          ),
      ],
    );
  }
}
