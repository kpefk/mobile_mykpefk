import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_mykpefk/core/widgets/change_badge.dart';
import 'package:mobile_mykpefk/core/widgets/lesson_card.dart';
import 'package:mobile_mykpefk/features/schedule/domain/schedule.dart';
import 'package:mobile_mykpefk/features/schedule/domain/schedule_changes.dart';
import 'package:mobile_mykpefk/features/schedule/presentation/change_details_sheet.dart';
import 'package:mobile_mykpefk/features/schedule/presentation/schedule_lesson_card.dart';

import '../../support/fixtures.dart';
import '../../support/teacher_fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  final student = MySchedule.fromJson(weekScheduleJson());
  final teacher = MySchedule.fromJson(teacherWeekJson());
  final tue = DateTime(2026, 12, 8);

  test('змінені заняття дня', () {
    final changed = changedLessons(student.lessonsOn(tue));
    expect(changed.map((l) => l.entryId), ['e2', 'e3']);
    expect(changed.first.changeLabel, 'інша аудиторія');
    expect(changed.last.changeLabel, 'скасовано');
    expect(changedLessons(student.lessonsOn(DateTime(2026, 12, 9))), isEmpty);
  });

  test('банер дня', () {
    final b = dayChangeBanner(tue, student.lessonsOn(tue))!;
    expect(b.title, '2 зміни на цей день');
    expect(b.description, 'Інша аудиторія, скасовано');
    expect(dayChangeBanner(DateTime(2026, 12, 9), const []), isNull);

    final t = dayChangeBanner(tue, teacher.lessonsOn(tue), teacher: true)!;
    expect(t.substitution, isTrue);
    expect(t.description, 'Програмування · КН-22 · 3 пара, ауд. 305');
  });

  group('банер на головній', () {
    test('студент: найближчі зміни, що ще не минули', () {
      final b = homeChangeBanner(student, DateTime(2026, 12, 8, 9))!;
      expect(b.title, 'Зміни в розкладі на сьогодні');
      expect(b.description, '2 пари: інша аудиторія, скасовано');
      expect(b.date, tue);

      // Після 3-ї пари змінених пар попереду немає.
      expect(homeChangeBanner(student, DateTime(2026, 12, 8, 13, 30)), isNull);
    });

    test('викладач: спершу власна заміна', () {
      final b = homeChangeBanner(teacher, DateTime(2026, 12, 8, 9), teacher: true)!;
      expect(b.substitution, isTrue);
      expect(b.title, 'Заміна сьогодні');
      expect(homeChangeBanner(teacher, DateTime(2026, 12, 8, 14), teacher: true), isNull);
    });

    test('відносний день', () {
      final now = DateTime(2026, 12, 8, 9);
      expect(relativeDay(DateTime(2026, 12, 9), now), 'завтра');
      expect(relativeDay(DateTime(2026, 12, 10), now), 'чт, 10 грудня');
    });
  });

  group('деталі зміни', () {
    test('інша аудиторія: було → стало', () {
      final d = ChangeDetails.of(student.lessonsOn(tue)[1]);
      expect(d.title, 'Програмування');
      expect(d.subtitle, 'Вівторок, 8 грудня · 2 пара · 10:00–11:20');
      expect(d.badge, ChangeBadgeType.room);
      final room = d.rows.firstWhere((r) => r.label == 'Аудиторія');
      expect(room.before, '214');
      expect(room.value, '305');
      expect(d.rows.firstWhere((r) => r.label == 'Викладач').before, isNull);
      expect(d.footnote, startsWith('Зміна діє лише на 8 грудня'));
    });

    test('скасовано: статус і причина', () {
      final d = ChangeDetails.of(student.lessonsOn(tue)[2]);
      expect(d.badge, ChangeBadgeType.cancelled);
      expect(d.reason, 'Хвороба викладача');
      expect(d.rows.last.value, 'Пару скасовано');
    });

    test('заміна викладача: «Вас призначено на заміну»', () {
      final lesson = teacher.lessonsOn(tue)[2];
      final d = ChangeDetails.of(lesson, teacherView: true);
      expect(d.title, 'Вас призначено на заміну');
      expect(d.badge, ChangeBadgeType.substitution);
      final who = d.rows.first;
      expect((who.before, who.value), ('Ткачук М. І.', 'Ви'));
      expect(d.rows.map((r) => r.label), contains('Група'));
      expect(d.reason, 'Лікарняний викладача');

      final card = LessonCardView.of(lesson, DateTime(2026, 12, 8, 7), teacherView: true);
      expect(card.state, LessonCardState.changed);
      expect(card.note, 'Ви на заміні замість Ткачук М. І. · Лікарняний викладача');
    });
  });
}
