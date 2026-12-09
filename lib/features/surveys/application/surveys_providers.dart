import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../data/surveys_repository.dart';
import '../domain/survey.dart';

/// Кількість непройдених опитувань (показник на головній).
final pendingSurveysProvider = FutureProvider<int>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(surveysRepositoryProvider).pendingCount();
}, retry: (_, _) => null);

/// Опитування студента (список і форми проходження).
final mySurveysProvider = FutureProvider<List<Survey>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(surveysRepositoryProvider).list();
}, retry: (_, _) => null);

/// Одне опитування зі списку; `null` — немає (закрите чи не для групи).
final surveyProvider = Provider.family<AsyncValue<Survey?>, String>(
  (ref, id) => ref
      .watch(mySurveysProvider)
      .whenData((all) => all.where((s) => s.id == id).firstOrNull),
);
