import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/utils/academic_calendar.dart';
import '../../../core/utils/clock.dart';
import '../../auth/application/session_controller.dart';
import '../data/electives_repository.dart';
import '../domain/elective.dart';

/// Навчальні роки для перемикача: поточний і наступний. ВК обирають навесні
/// (квітень–травень) на наступний рік, тож з березня по серпень типово
/// відкривається наступний.
final electiveYearsProvider = Provider<({String current, String next, String initial})>((ref) {
  final now = ref.watch(clockProvider)();
  final current = AcademicCalendar.academicYearOf(now);
  final start = int.parse(current.substring(0, 4));
  final next = '${start + 1}-${start + 2}';
  final spring = now.month >= DateTime.march && now.month <= DateTime.august;
  return (current: current, next: next, initial: spring ? next : current);
});

/// Блоки року з моїм вибором.
final electiveBlocksProvider =
    FutureProvider.family<List<ElectiveBlockView>, String>((ref, year) async {
      ref.watch(currentUserIdProvider);
      final repo = ref.watch(electivesRepositoryProvider);
      final (seasons, selections) = await (
        repo.blocks(year),
        repo.selections(year),
      ).wait;
      return ElectiveBlockView.combine(seasons, selections);
    }, retry: (_, _) => null);

final electiveActionsProvider = Provider<ElectiveActions>(
  (ref) => ElectiveActions(ref.watch(electivesRepositoryProvider)),
);

/// Вибір і зміна вибору за правилами бекенду: обрати — якщо вибору немає
/// (OPEN/LATE); змінити — скасувати поточний (лише OPEN) і обрати інший.
class ElectiveActions {
  ElectiveActions(this._repo);

  final ElectivesRepository _repo;

  Future<void> pick(ElectiveBlockView view, String componentId) async {
    final current = view.selection;
    if (current != null) {
      if (current.componentId == componentId) return;
      await _repo.cancel(current.id);
      try {
        await _repo.select(seasonId: view.season.id, componentId: componentId);
      } on ApiException catch (e) {
        throw ApiException(
          'Попередній вибір скасовано, але новий не збережено: ${e.message}',
          statusCode: e.statusCode,
        );
      }
      return;
    }
    await _repo.select(seasonId: view.season.id, componentId: componentId);
  }
}
