import '../../../core/utils/date_format.dart';
import '../../../core/utils/plural.dart';
import 'schedule.dart';

/// Зміни в розкладі (з полів `status`/`change`/`isSubstitute` відповіді
/// `/schedule/me`) — для банерів, позначок днів і шторки деталей.
extension LessonChangeInfo on ScheduleLesson {
  /// Заняття змінене, скасоване або перенесене.
  bool get isChanged => change != null || status != LessonStatus.scheduled;

  /// Тип зміни (`MOVED` зі статусом, скасування без `change` — теж).
  ChangeType? get changeType =>
      change?.type ??
      switch (status) {
        LessonStatus.cancelled => ChangeType.cancelled,
        LessonStatus.moved => ChangeType.moved,
        LessonStatus.scheduled => null,
      };

  /// `інша аудиторія` / `заміна викладача` / `перенесено` / `скасовано`.
  String? get changeLabel => switch (changeType) {
    ChangeType.cancelled => 'скасовано',
    ChangeType.teacherChange => 'заміна викладача',
    ChangeType.roomChange => 'інша аудиторія',
    ChangeType.moved => 'перенесено',
    ChangeType.unknown => 'зміна',
    null => null,
  };
}

/// Змінені заняття дня (по одному на запис розкладу).
List<ScheduleLesson> changedLessons(Iterable<ScheduleLesson> lessons) {
  final seen = <String>{};
  return [
    for (final l in lessons)
      if (l.isChanged && seen.add('${l.entryId}|${l.slotNumber}')) l,
  ];
}

/// Текст банера: заголовок, опис і дата, на яку веде натискання.
class ChangeBannerInfo {
  const ChangeBannerInfo({
    required this.title,
    required this.description,
    required this.date,
    this.substitution = false,
  });

  final String title;
  final String description;
  final DateTime date;

  /// Банер про власну заміну викладача.
  final bool substitution;
}

String _describe(List<ScheduleLesson> changed) {
  final labels = <String>[];
  for (final l in changed) {
    final label = l.changeLabel;
    if (label != null && !labels.contains(label)) labels.add(label);
  }
  return labels.join(', ');
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Банер над парами вибраного дня («3 зміни на цей день»); `null` — змін немає.
ChangeBannerInfo? dayChangeBanner(
  DateTime date,
  List<ScheduleLesson> lessons, {
  bool teacher = false,
}) {
  if (teacher) {
    final sub = lessons
        .where((l) => l.isSubstitute && l.takesPlace)
        .firstOrNull;
    if (sub != null) {
      return ChangeBannerInfo(
        title: 'Ви на заміні в цей день',
        description: substitutionDescription(sub),
        date: date,
        substitution: true,
      );
    }
  }
  final changed = changedLessons(lessons);
  if (changed.isEmpty) return null;
  return ChangeBannerInfo(
    title:
        '${pluralCount(changed.length, 'зміна', 'зміни', 'змін')} на цей день',
    description: _capitalize(_describe(changed)),
    date: date,
  );
}

/// `Фізика · КН-22 · 3 пара, ауд. 210`.
String substitutionDescription(ScheduleLesson l) => [
  l.subjectName,
  l.groupName,
  '${l.slotNumber} пара${l.classroom == null ? '' : ', ауд. ${l.classroom!.number}'}',
].join(' · ');

/// `сьогодні` / `завтра` / `чт, 10 грудня`.
String relativeDay(DateTime date, DateTime now) {
  final today = now.dateOnly;
  if (date.isSameDay(today)) return 'сьогодні';
  if (date.isSameDay(today.addDays(1))) return 'завтра';
  return AppDateFormat.shortWeekdayDayMonth(date);
}

/// Банер на головній: найближчий день (від сьогодні) зі змінами; для
/// викладача спершу — власна заміна. Минулі сьогоднішні пари не враховуються.
ChangeBannerInfo? homeChangeBanner(
  MySchedule schedule,
  DateTime now, {
  bool teacher = false,
}) {
  bool upcoming(ScheduleLesson l) {
    final end = l.endTime;
    return end == null ? !l.date.isBefore(now.dateOnly) : end.isAfter(now);
  }

  if (teacher) {
    for (final d in schedule.days) {
      final sub = d.lessons
          .where((l) => l.isSubstitute && l.takesPlace && upcoming(l))
          .firstOrNull;
      if (sub != null) {
        return ChangeBannerInfo(
          title: 'Заміна ${relativeDay(d.date, now)}',
          description: substitutionDescription(sub),
          date: d.date,
          substitution: true,
        );
      }
    }
  }
  for (final d in schedule.days) {
    final changed = changedLessons(d.lessons.where(upcoming));
    if (changed.isEmpty) continue;
    return ChangeBannerInfo(
      title: 'Зміни в розкладі на ${relativeDay(d.date, now)}',
      description:
          '${pluralCount(changed.length, 'пара', 'пари', 'пар')}: '
          '${_describe(changed)}',
      date: d.date,
    );
  }
  return null;
}
