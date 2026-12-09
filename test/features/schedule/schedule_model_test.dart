import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_mykpefk/core/widgets/change_badge.dart';
import 'package:mobile_mykpefk/core/widgets/lesson_card.dart';
import 'package:mobile_mykpefk/features/schedule/domain/schedule.dart';
import 'package:mobile_mykpefk/features/schedule/presentation/schedule_lesson_card.dart';

import '../../support/fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  final schedule = MySchedule.fromJson(weekScheduleJson());
  final tuesday = DateTime(2026, 12, 8);

  test('розбирає відповідь /schedule/me', () {
    expect(schedule.days, hasLength(7));
    final lessons = schedule.lessonsOn(tuesday);
    expect(lessons, hasLength(4));

    final lab = lessons[1];
    expect(lab.kind, LessonKind.lab);
    expect(lab.kind.label, 'Лабораторна');
    expect(lab.startsAt, '10:00');
    expect(lab.startTime, DateTime(2026, 12, 8, 10));
    expect(lab.classroom!.number, '305');
    expect(lab.teacher!.shortName, 'Мельник А. С.');
    expect(lab.change!.type, ChangeType.roomChange);
    expect(lab.change!.before.classroom!.number, '214');

    final cancelled = lessons[2];
    expect(cancelled.status, LessonStatus.cancelled);
    expect(cancelled.takesPlace, isFalse);
    expect(cancelled.change!.after, isNull);
    expect(cancelled.change!.reason, 'Хвороба викладача');
  });

  test('невідомий тип заняття не ламає розбір', () {
    expect(LessonKind.fromApi('SOMETHING_NEW'), LessonKind.other);
    expect(LessonStatus.fromApi(null), LessonStatus.scheduled);
  });

  test('наступна пара: поточна, потім наступна без скасованих', () {
    expect(
      schedule.nextLesson(DateTime(2026, 12, 8, 10, 30))!.entryId,
      'e2',
    );
    // Після 2-ї пари 3-тя скасована — наступна 4-та.
    expect(
      schedule.nextLesson(DateTime(2026, 12, 8, 11, 30))!.entryId,
      'e4',
    );
    expect(schedule.nextLesson(DateTime(2026, 12, 8, 15)), isNull);
  });

  test('стан картки за статусом і зміною', () {
    final lessons = schedule.lessonsOn(tuesday);

    final now = LessonCardView.of(lessons[0], DateTime(2026, 12, 8, 9));
    expect(now.state, LessonCardState.now);

    final later = LessonCardView.of(lessons[0], DateTime(2026, 12, 8, 10));
    expect(later.state, LessonCardState.normal);

    final room = LessonCardView.of(lessons[1], DateTime(2026, 12, 8, 7));
    expect(room.state, LessonCardState.changed);
    expect(room.changeType, ChangeBadgeType.room);
    expect(room.note, 'ауд. 214 → ауд. 305');

    final cancelled = LessonCardView.of(lessons[2], DateTime(2026, 12, 8, 7));
    expect(cancelled.state, LessonCardState.cancelled);
    expect(cancelled.note, 'Хвороба викладача');
  });

  test('перенесення: «на» для старого місця, «з» для нового', () {
    Map<String, dynamic> moved(String status, String date, int slot) => {
      'entryId': 'm1',
      'date': date,
      'slotNumber': slot,
      'startsAt': '08:30',
      'endsAt': '09:50',
      'subjectName': 'Фізика',
      'lessonType': 'PRACTICE',
      'groupName': 'КН-21',
      'status': status,
      'change': {
        'type': 'MOVED',
        'before': {'date': '2026-12-08', 'slotNumber': 1},
        'after': {'date': '2026-12-10', 'slotNumber': 3},
        'reason': null,
      },
    };
    final out = LessonCardView.of(
      ScheduleLesson.fromJson(moved('MOVED', '2026-12-08', 1)),
      DateTime(2026, 12, 7),
    );
    expect(out.changeType, ChangeBadgeType.moved);
    expect(out.note, 'Перенесено на чт, 10 грудня, 3 пара');

    final into = LessonCardView.of(
      ScheduleLesson.fromJson(moved('SCHEDULED', '2026-12-10', 3)),
      DateTime(2026, 12, 7),
    );
    expect(into.note, 'Перенесено з вт, 8 грудня, 1 пара');
  });
}
