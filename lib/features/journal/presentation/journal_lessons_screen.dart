import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/day_chip.dart';
import '../../../core/widgets/list_item_nav.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../application/journal_controller.dart';

/// Вкладка «Журнал» викладача: заняття за день (`GET /attendance/lessons`),
/// вибір дня тижня (майбутні дні недоступні — так вимагає бекенд). Push
/// «Журнал не заповнено» відкриває `/journal?date=YYYY-MM-DD`.
class JournalLessonsScreen extends ConsumerStatefulWidget {
  const JournalLessonsScreen({super.key, this.initialDate});

  final DateTime? initialDate;

  @override
  ConsumerState<JournalLessonsScreen> createState() =>
      _JournalLessonsScreenState();
}

class _JournalLessonsScreenState extends ConsumerState<JournalLessonsScreen> {
  @override
  void initState() {
    super.initState();
    final d = widget.initialDate;
    if (d != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(journalDateProvider.notifier).select(d);
      });
    }
  }

  @override
  void didUpdateWidget(JournalLessonsScreen old) {
    super.didUpdateWidget(old);
    final d = widget.initialDate;
    if (d != null &&
        (old.initialDate == null || !d.isSameDay(old.initialDate!))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(journalDateProvider.notifier).select(d);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = ref.watch(clockProvider)().dateOnly;
    final date = ref.watch(journalDateProvider);
    final notifier = ref.read(journalDateProvider.notifier);
    final lessons = ref.watch(journalLessonsProvider(date));
    final monday = date.mondayOfWeek;

    Future<void> pickDate() async {
      final picked = await showDatePicker(
        context: context,
        initialDate: date,
        firstDate: today.addDays(-120),
        lastDate: today,
        helpText: 'Дата заняття',
      );
      if (picked != null) notifier.select(picked);
    }

    return Scaffold(
      appBar: MainAppBar(
        title: 'Журнал',
        subtitle: AppDateFormat.weekdayDayMonth(date),
        action: AppBarAction(
          icon: LucideIcons.calendar,
          tooltip: 'Обрати дату',
          onPressed: pickDate,
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(journalLessonsProvider(date).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: [
            GestureDetector(
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v.abs() < 200) return;
                notifier.select(date.addDays(v < 0 ? 7 : -7));
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 6; i++)
                    Opacity(
                      opacity: monday.addDays(i).isAfter(today) ? 0.4 : 1,
                      child: DayChip(
                        weekday: AppDateFormat.weekdayShort(monday.addDays(i)),
                        day: '${monday.addDays(i).day}',
                        active: monday.addDays(i).isSameDay(date),
                        semanticLabel: AppDateFormat.weekdayDayMonth(
                          monday.addDays(i),
                        ),
                        onTap: monday.addDays(i).isAfter(today)
                            ? null
                            : () => notifier.select(monday.addDays(i)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s4),
            ...lessons.when(
              skipLoadingOnRefresh: true,
              loading: () => const [LoadingView()],
              error: (e, _) => [
                MessageView.error(
                  e,
                  onRetry: () => ref.invalidate(journalLessonsProvider(date)),
                ),
              ],
              data: (list) => list.isEmpty
                  ? const [
                      MessageView(
                        icon: LucideIcons.bookOpen,
                        title: 'Занять немає',
                        message: 'Цього дня у вас немає пар за розкладом.',
                      ),
                    ]
                  : [
                      Text(
                        pluralCount(
                          list.length,
                          'заняття',
                          'заняття',
                          'занять',
                        ),
                        style: AppText.body.copyWith(color: c.mutedForeground),
                      ),
                      const SizedBox(height: AppSpace.s3),
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.s4,
                          vertical: AppSpace.s1,
                        ),
                        child: Column(
                          children: [
                            for (final l in list)
                              NavListItem(
                                icon: l.hasSession
                                    ? LucideIcons.bookCheck
                                    : LucideIcons.bookOpen,
                                label:
                                    '${l.slotNumber} пара · ${l.subjectName}',
                                value: l.subgroupNumber == null
                                    ? l.groupName
                                    : '${l.groupName}/${l.subgroupNumber}',
                                onTap: () => context.go(
                                  Routes.journalLesson(l.scheduleEntryId, date),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}
