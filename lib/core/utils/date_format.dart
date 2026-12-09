import 'package:intl/intl.dart';

/// Формати дат українською (`intl`, локаль `uk`). Назви днів і місяців intl
/// віддає з малої літери — у заголовках робимо першу велику.
abstract final class AppDateFormat {
  static const _locale = 'uk';

  /// `Вівторок, 8 грудня`.
  static String weekdayDayMonth(DateTime d) =>
      _capitalize(DateFormat('EEEE, d MMMM', _locale).format(d));

  /// `Грудень 2026`.
  static String monthYear(DateTime d) =>
      _capitalize(DateFormat('LLLL y', _locale).format(d));

  /// `Вт`.
  static String weekdayShort(DateTime d) =>
      _capitalize(DateFormat('E', _locale).format(d));

  /// `чт, 10 грудня`.
  static String shortWeekdayDayMonth(DateTime d) =>
      DateFormat('E, d MMMM', _locale).format(d);

  /// `2026-12-08` (формат запитів до бекенду).
  static String isoDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// Календарні дати без часу.
extension DateOnly on DateTime {
  DateTime get dateOnly => DateTime(year, month, day);

  /// Понеділок тижня цієї дати.
  DateTime get mondayOfWeek => DateTime(year, month, day - (weekday - 1));

  /// Через [days] календарних днів (без зсуву через перехід на літній час).
  DateTime addDays(int days) => DateTime(year, month, day + days);

  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;
}
