/// Навчальний календар — ті самі правила, що в бекенді
/// (`src/attendance/attendance.calendar.ts`).
abstract final class AcademicCalendar {
  /// Навчальний рік дати: з вересня — `2026-2027`, до серпня — `2025-2026`.
  static String academicYearOf(DateTime date) {
    final y = date.year;
    return date.month >= DateTime.september ? '$y-${y + 1}' : '${y - 1}-$y';
  }

  /// Семестр навчального року: 1 — вересень–січень, 2 — лютий–серпень.
  static int termOf(DateTime date) =>
      date.month >= DateTime.september || date.month == DateTime.january
      ? 1
      : 2;

  /// Наскрізний номер семестру групи (1…8) → семестр навчального року:
  /// непарні — осінні (1), парні — весняні (2).
  static int termOfSemester(int semesterNumber) => semesterNumber.isOdd ? 1 : 2;

  /// `2026-2027` → `2026–2027` (як у макетах).
  static String displayYear(String academicYear) =>
      academicYear.replaceAll('-', '–');
}
