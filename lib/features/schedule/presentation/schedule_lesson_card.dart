import 'package:flutter/material.dart';

import '../../../core/utils/date_format.dart';
import '../../../core/widgets/change_badge.dart';
import '../../../core/widgets/lesson_card.dart';
import '../../../core/widgets/lesson_type_badge.dart';
import '../domain/schedule.dart';

/// [LessonCard] для заняття з `GET /schedule/me`: стан картки, бейдж і
/// примітка зміни виводяться з `status` і `change`.
class ScheduleLessonCard extends StatelessWidget {
  const ScheduleLessonCard({
    super.key,
    required this.lesson,
    required this.now,
    this.showTeacher = true,
    this.onTap,
  });

  final ScheduleLesson lesson;
  final DateTime now;

  /// Викладачеві в його розкладі замість себе показуємо групу.
  final bool showTeacher;

  /// Напр. відкрити журнал заняття (викладач).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final view = LessonCardView.of(lesson, now, teacherView: !showTeacher);
    return LessonCard(
      state: view.state,
      slotLabel: '${lesson.slotNumber} пара',
      start: lesson.startsAt,
      end: lesson.endsAt,
      subject: lesson.subjectName,
      typeLabel: lesson.kind.label,
      typeTone: toneOf(lesson.kind),
      room: roomLabel(lesson.classroom, online: lesson.onlineUrl != null),
      teacher: showTeacher ? lesson.teacher?.shortName : _groupLabel(lesson),
      changeType: view.changeType,
      note: view.note,
      onTap: onTap,
    );
  }

  static String _groupLabel(ScheduleLesson l) => l.subgroupNumber == null
      ? 'Група ${l.groupName}'
      : 'Група ${l.groupName}, ${l.subgroupNumber} підгр.';

  static LessonTypeTone toneOf(LessonKind kind) => switch (kind) {
    LessonKind.lecture => LessonTypeTone.lecture,
    LessonKind.practice => LessonTypeTone.practice,
    LessonKind.lab => LessonTypeTone.lab,
    _ => LessonTypeTone.seminar,
  };

  static String? roomLabel(ClassroomRef? room, {bool online = false}) {
    if (room != null) return 'Ауд. ${room.number}';
    return online ? 'Онлайн' : null;
  }
}

/// Як показати заняття: стан [LessonCard], бейдж і текст зміни.
class LessonCardView {
  const LessonCardView({required this.state, this.changeType, this.note});

  final LessonCardState state;
  final ChangeBadgeType? changeType;
  final String? note;

  /// [teacherView] — розклад викладача: власна заміна показується як
  /// «Ви на заміні замість …».
  static LessonCardView of(
    ScheduleLesson lesson,
    DateTime now, {
    bool teacherView = false,
  }) {
    final change = lesson.change;
    String withReason(String text) {
      final reason = change?.reason?.trim();
      return reason == null || reason.isEmpty ? text : '$text · $reason';
    }

    if (lesson.status == LessonStatus.cancelled ||
        change?.type == ChangeType.cancelled) {
      final reason = change?.reason?.trim();
      return LessonCardView(
        state: LessonCardState.cancelled,
        changeType: ChangeBadgeType.cancelled,
        note: reason == null || reason.isEmpty ? 'Пару скасовано' : reason,
      );
    }

    if (change != null) {
      switch (change.type) {
        case ChangeType.teacherChange when teacherView && lesson.isSubstitute:
          final original = change.before.teacher?.shortName;
          return LessonCardView(
            state: LessonCardState.changed,
            changeType: ChangeBadgeType.substitution,
            note: withReason(
              original == null
                  ? 'Ви на заміні'
                  : 'Ви на заміні замість $original',
            ),
          );
        case ChangeType.teacherChange:
          final before = change.before.teacher?.shortName ?? '—';
          final after = change.after?.teacher?.shortName ?? '—';
          return LessonCardView(
            state: LessonCardState.changed,
            changeType: ChangeBadgeType.substitution,
            note: withReason('$before → $after'),
          );
        case ChangeType.roomChange:
          final before = change.before.classroom?.number ?? '—';
          final after = change.after?.classroom?.number ?? '—';
          return LessonCardView(
            state: LessonCardState.changed,
            changeType: ChangeBadgeType.room,
            note: withReason('ауд. $before → ауд. $after'),
          );
        case ChangeType.moved:
          final movedOut = lesson.status == LessonStatus.moved;
          final target = movedOut ? change.after : change.before;
          final where = target == null
              ? ''
              : ' ${movedOut ? 'на' : 'з'} '
                    '${AppDateFormat.shortWeekdayDayMonth(target.date)}, '
                    '${target.slotNumber} пара';
          return LessonCardView(
            state: LessonCardState.changed,
            changeType: ChangeBadgeType.moved,
            note: withReason('Перенесено$where'),
          );
        case ChangeType.cancelled:
        case ChangeType.unknown:
          break;
      }
    }

    final start = lesson.startTime;
    final end = lesson.endTime;
    final isNow =
        start != null &&
        end != null &&
        !now.isBefore(start) &&
        now.isBefore(end);
    return LessonCardView(
      state: isNow ? LessonCardState.now : LessonCardState.normal,
    );
  }
}
