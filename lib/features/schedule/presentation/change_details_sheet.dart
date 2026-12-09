import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/change_badge.dart';
import '../../../core/widgets/lesson_type_badge.dart';
import '../domain/schedule.dart';
import '../domain/schedule_changes.dart';
import 'schedule_lesson_card.dart';

/// Рядок порівняння «було → стало» (`Compare` у макеті).
class ChangeRow {
  const ChangeRow(this.label, this.value, {this.before});

  final String label;
  final String value;

  /// Попереднє значення (закреслене сірим, зі стрілкою); `null` — без змін.
  final String? before;
}

/// Вміст шторки деталей зміни / заміни (Figma 75:3056, 78:3919).
class ChangeDetails {
  const ChangeDetails({
    required this.title,
    required this.subtitle,
    required this.rows,
    required this.footnote,
    this.badge,
    this.reason,
  });

  /// [teacherView] — розклад викладача (власна заміна — «Вас призначено…»).
  factory ChangeDetails.of(ScheduleLesson l, {bool teacherView = false}) {
    final change = l.change;
    final type = l.changeType;
    final dateText = AppDateFormat.weekdayDayMonth(l.date);
    final time = l.startsAt == null
        ? '${l.slotNumber} пара'
        : '${l.slotNumber} пара · ${l.startsAt}–${l.endsAt ?? ''}';
    String? room(ClassroomRef? r) => r?.number;
    String? teacher(TeacherRef? t) => t?.shortName;
    final rows = <ChangeRow>[];
    final mySubstitution = teacherView && l.isSubstitute;

    if (mySubstitution) {
      rows.add(
        ChangeRow('Викладач', 'Ви', before: teacher(change?.before.teacher)),
      );
      rows.add(ChangeRow('Група', l.groupName));
      if (l.classroom != null) {
        rows.add(ChangeRow('Аудиторія', l.classroom!.number));
      }
    } else {
      final beforeRoom = room(change?.before.classroom);
      final afterRoom = room(l.classroom);
      if (afterRoom != null || beforeRoom != null) {
        rows.add(
          ChangeRow(
            'Аудиторія',
            afterRoom ?? '—',
            before: type == ChangeType.roomChange && beforeRoom != afterRoom
                ? beforeRoom
                : null,
          ),
        );
      }
      final beforeTeacher = teacher(change?.before.teacher);
      final afterTeacher = teacher(l.teacher);
      if (teacherView) {
        rows.add(ChangeRow('Група', l.groupName));
      } else if (afterTeacher != null || beforeTeacher != null) {
        rows.add(
          ChangeRow(
            'Викладач',
            afterTeacher ?? '—',
            before:
                type == ChangeType.teacherChange &&
                    beforeTeacher != afterTeacher
                ? beforeTeacher
                : null,
          ),
        );
      }
      if (type == ChangeType.moved && change?.after != null) {
        final b = change!.before;
        final a = change.after!;
        String at(LessonState s) =>
            '${AppDateFormat.shortWeekdayDayMonth(s.date)}, ${s.slotNumber} пара';
        rows.add(ChangeRow('Коли', at(a), before: at(b)));
      } else {
        rows.add(
          ChangeRow(
            'Час',
            l.startsAt == null
                ? '${l.slotNumber} пара'
                : '${l.startsAt}–${l.endsAt ?? ''}',
          ),
        );
      }
      if (type == ChangeType.cancelled) {
        rows.add(const ChangeRow('Статус', 'Пару скасовано'));
      }
    }

    final reason = change?.reason?.trim();
    return ChangeDetails(
      title: mySubstitution ? 'Вас призначено на заміну' : l.subjectName,
      subtitle: mySubstitution
          ? '${l.subjectName} · ${dateText.toLowerCase()} · $time'
          : '$dateText · $time',
      rows: rows,
      badge: mySubstitution
          ? ChangeBadgeType.substitution
          : switch (type) {
              ChangeType.cancelled => ChangeBadgeType.cancelled,
              ChangeType.teacherChange => ChangeBadgeType.substitution,
              ChangeType.roomChange => ChangeBadgeType.room,
              ChangeType.moved => ChangeBadgeType.moved,
              _ => null,
            },
      reason: reason == null || reason.isEmpty ? null : reason,
      footnote:
          'Зміна діє лише на ${DateFormat('d MMMM', 'uk').format(l.date)}. '
          'Тижневий розклад не змінюється.',
    );
  }

  final String title;
  final String subtitle;
  final List<ChangeRow> rows;
  final ChangeBadgeType? badge;
  final String? reason;
  final String footnote;
}

/// Показати шторку деталей зміни. [onOpenJournal] — кнопка викладача.
Future<void> showChangeDetailsSheet(
  BuildContext context,
  ScheduleLesson lesson, {
  bool teacherView = false,
  VoidCallback? onOpenJournal,
}) {
  final c = context.colors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.x3l)),
    ),
    builder: (context) => ChangeDetailsSheet(
      lesson: lesson,
      teacherView: teacherView,
      onOpenJournal: onOpenJournal,
    ),
  );
}

class ChangeDetailsSheet extends StatelessWidget {
  const ChangeDetailsSheet({
    super.key,
    required this.lesson,
    this.teacherView = false,
    this.onOpenJournal,
  });

  final ScheduleLesson lesson;
  final bool teacherView;
  final VoidCallback? onOpenJournal;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = ChangeDetails.of(lesson, teacherView: teacherView);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s5,
          10,
          AppSpace.s5,
          AppSpace.s4,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s4,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: c.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                LessonTypeBadge(
                  label: lesson.kind.label,
                  tone: ScheduleLessonCard.toneOf(lesson.kind),
                ),
                if (d.badge != null) ChangeBadge(type: d.badge!),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s1,
              children: [
                Text(d.title, style: AppText.h2.copyWith(color: c.foreground)),
                Text(
                  d.subtitle,
                  style: AppText.body.copyWith(color: c.mutedForeground),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s4,
                vertical: AppSpace.s1,
              ),
              decoration: BoxDecoration(
                color: c.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: c.border),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < d.rows.length; i++)
                    _CompareRow(row: d.rows[i], divider: i < d.rows.length - 1),
                ],
              ),
            ),
            if (d.reason != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    'Причина',
                    style: AppText.caption.copyWith(color: c.mutedForeground),
                  ),
                  Text(
                    d.reason!,
                    style: AppText.body.copyWith(color: c.foreground),
                  ),
                ],
              ),
            Text(
              d.footnote,
              style: AppText.caption.copyWith(color: c.mutedForeground),
            ),
            if (onOpenJournal != null)
              AppButton(
                label: 'Відкрити журнал заняття',
                onPressed: () {
                  Navigator.pop(context);
                  onOpenJournal!();
                },
              ),
            AppButton(
              label: 'Зрозуміло',
              variant: onOpenJournal == null
                  ? AppButtonVariant.primary
                  : AppButtonVariant.outline,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({required this.row, required this.divider});

  final ChangeRow row;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
      decoration: BoxDecoration(
        border: divider ? Border(bottom: BorderSide(color: c.border)) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s3,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              row.label,
              style: AppText.body.copyWith(color: c.mutedForeground),
            ),
          ),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.s2,
              children: [
                if (row.before != null) ...[
                  Text(
                    row.before!,
                    style: AppText.body.copyWith(color: c.mutedForeground),
                  ),
                  Icon(
                    LucideIcons.arrowRight,
                    size: 14,
                    color: c.mutedForeground,
                  ),
                ],
                Text(
                  row.value,
                  style: AppText.bodyMedium.copyWith(
                    color: c.foreground,
                    fontWeight: row.before != null
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
