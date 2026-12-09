import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/academic_calendar.dart';
import '../../../core/utils/clock.dart';
import '../../auth/application/session_controller.dart';
import '../data/journal_repository.dart';
import '../domain/my_journal.dart';

/// Поточний навчальний рік (`2026-2027`).
final currentAcademicYearProvider = Provider<String>(
  (ref) => AcademicCalendar.academicYearOf(ref.watch(clockProvider)()),
);

/// Поточний семестр навчального року (1/2).
final currentTermProvider = Provider<int>(
  (ref) => AcademicCalendar.termOf(ref.watch(clockProvider)()),
);

/// Оцінки й відвідуваність студента за поточний навчальний рік.
final myJournalProvider = FutureProvider<MyJournal>((ref) {
  ref.watch(currentUserIdProvider);
  return ref
      .watch(journalRepositoryProvider)
      .fetch(ref.watch(currentAcademicYearProvider));
}, retry: (_, _) => null);
