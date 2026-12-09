import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'academic_calendar.dart';
import 'clock.dart';

/// Навчальний рік (`2026-2027`) і семестр року (1 — осінній, 2 — весняний)
/// «зараз» за [clockProvider].
final academicNowProvider = Provider<(String, int)>((ref) {
  final now = ref.watch(clockProvider)();
  return (AcademicCalendar.academicYearOf(now), AcademicCalendar.termOf(now));
});
