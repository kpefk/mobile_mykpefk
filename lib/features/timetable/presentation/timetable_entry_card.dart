import 'package:flutter/material.dart';

import '../../../core/widgets/lesson_card.dart';
import '../../schedule/presentation/schedule_lesson_card.dart';
import '../domain/timetable.dart';

/// [LessonCard] для заняття тижневого розкладу: час — за зміною групи
/// (у розкладі викладача невідомий), періодичність і підгрупа — окремим
/// рядком, у розкладі викладача замість викладача — група.
class TimetableEntryCard extends StatelessWidget {
  const TimetableEntryCard({
    super.key,
    required this.entry,
    this.shift,
    this.showGroup = false,
  });

  final TimetableEntry entry;
  final int? shift;
  final bool showGroup;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final bell = shift == null
        ? null
        : BellTimes.of(e.slotNumber, shift: shift!);
    return LessonCard(
      state: LessonCardState.normal,
      slotLabel: '${e.slotNumber} пара',
      start: bell?.$1,
      end: bell?.$2,
      subject: e.subjectName,
      typeLabel: e.kind.label,
      typeTone: ScheduleLessonCard.toneOf(e.kind),
      room: e.classroomNumber != null
          ? 'Ауд. ${e.classroomNumber}'
          : (e.online ? 'Онлайн' : null),
      teacher: showGroup
          ? (e.groupName == null ? null : 'Група ${e.groupName}')
          : e.teacherName,
      period: e.periodLabel,
    );
  }
}
