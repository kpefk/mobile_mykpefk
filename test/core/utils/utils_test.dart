import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_mykpefk/core/utils/academic_calendar.dart';
import 'package:mobile_mykpefk/core/utils/date_format.dart';
import 'package:mobile_mykpefk/core/utils/plural.dart';
import 'package:mobile_mykpefk/core/utils/vocative.dart';

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  test('множина українською', () {
    expect(pluralCount(1, 'пара', 'пари', 'пар'), '1 пара');
    expect(pluralCount(3, 'пара', 'пари', 'пар'), '3 пари');
    expect(pluralCount(5, 'пара', 'пари', 'пар'), '5 пар');
    expect(pluralCount(11, 'пара', 'пари', 'пар'), '11 пар');
    expect(pluralCount(22, 'пара', 'пари', 'пар'), '22 пари');
  });

  test('навчальний рік і семестр — як у бекенді', () {
    expect(AcademicCalendar.academicYearOf(DateTime(2026, 12, 8)), '2026-2027');
    expect(AcademicCalendar.academicYearOf(DateTime(2027, 3, 1)), '2026-2027');
    expect(AcademicCalendar.termOf(DateTime(2027, 1, 20)), 1);
    expect(AcademicCalendar.termOf(DateTime(2027, 2, 1)), 2);
    expect(AcademicCalendar.termOfSemester(3), 1);
    expect(AcademicCalendar.termOfSemester(4), 2);
  });

  test('формати дат uk', () {
    final d = DateTime(2026, 12, 8);
    expect(AppDateFormat.weekdayDayMonth(d), 'Вівторок, 8 грудня');
    expect(AppDateFormat.monthYear(d), 'Грудень 2026');
    expect(AppDateFormat.weekdayShort(d), 'Вт');
    expect(AppDateFormat.isoDate(d), '2026-12-08');
    expect(d.mondayOfWeek, DateTime(2026, 12, 7));
  });

  test('кличний відмінок імені', () {
    expect(vocativeName('Олена'), 'Олено');
    expect(vocativeName('Марія'), 'Маріє');
    expect(vocativeName('Андрій'), 'Андрію');
    expect(vocativeName('Іван'), 'Іване');
    expect(vocativeName('Петро'), 'Петре');
    expect(vocativeName('Олег'), 'Олеже');
    expect(vocativeName('Василь'), 'Василю');
  });
}
