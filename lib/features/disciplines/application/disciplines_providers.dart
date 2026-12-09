import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/current_term.dart';
import '../../auth/application/session_controller.dart';
import '../data/disciplines_repository.dart';
import '../domain/discipline_summary.dart';

/// Дисципліни з журналом поточного навчального року.
final journalOptionsProvider = FutureProvider<List<JournalOption>>((ref) {
  ref.watch(currentUserIdProvider);
  final (year, _) = ref.watch(academicNowProvider);
  return ref.watch(disciplinesRepositoryProvider).options(year);
}, retry: (_, _) => null);

/// Ключ зведення: група, дисципліна, рік, наскрізний семестр.
typedef SummaryKey = ({
  String groupId,
  String componentTermId,
  String academicYear,
  int semesterNumber,
});

final disciplineSummaryProvider =
    FutureProvider.family<DisciplineSummary, SummaryKey>((ref, k) {
      ref.watch(currentUserIdProvider);
      return ref
          .watch(disciplinesRepositoryProvider)
          .summary(
            componentTermId: k.componentTermId,
            groupId: k.groupId,
            academicYear: k.academicYear,
            semesterNumber: k.semesterNumber,
          );
    }, retry: (_, _) => null);
